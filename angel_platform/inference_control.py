"""Single request lifecycle and cancellable upstream HTTP transport."""
import http.client
import json
import os
import socket
import threading
import time
from urllib.parse import urlsplit

class Cancelled(RuntimeError): pass
class InferenceFailure(RuntimeError): pass

class Generation:
    def __init__(self, request_id, model):
        self.id, self.model = request_id, model
        self.cancelled = threading.Event()
        self.lock = threading.Lock()
        self.connection = None
        self.socket = None
        self.completed = False
        self.phase = 'Preparing context'
        self.started = time.monotonic()
    def check(self):
        if self.cancelled.is_set(): raise Cancelled('Generation stopped by user.')
    def attach(self, connection):
        with self.lock:
            self.connection = connection
            self.socket = connection.sock
            self.check()
    def cancel(self):
        with self.lock:
            if self.completed: return False
            self.cancelled.set()
            self.phase = 'Stopping'
            sock = self.socket
            if sock:
                try: sock.shutdown(socket.SHUT_RDWR)
                except OSError: pass
            return True
    def complete(self):
        with self.lock:
            self.check()
            self.completed = True
            self.phase = "Saving response"
    def snapshot(self):
        return {'request_id':self.id,'model':self.model,'phase':self.phase,'elapsed_seconds':round(time.monotonic()-self.started,1)}

class GenerationRegistry:
    def __init__(self):
        self.lock = threading.RLock()
        self.current = None
        self.last = None
    def begin(self, request_id, model):
        with self.lock:
            if self.current: raise ValueError('Another generation is active. Stop it or wait before sending a new message.')
            self.current = Generation(request_id, model)
            return self.current
    def finish(self, generation):
        with self.lock:
            if self.current is generation: self.current = None
    def stop(self, request_id):
        with self.lock:
            if not self.current or self.current.id != request_id: return False
            return self.current.cancel()
    def snapshot(self):
        with self.lock:
            return self.current.snapshot() if self.current else None
    def metrics(self, data):
        with self.lock: self.last = data

REGISTRY = GenerationRegistry()
LOCAL = threading.local()

def stream_chat(base, model, messages, generation=None):
    url = urlsplit(base)
    if url.scheme != 'http' or not url.hostname or url.path not in ('','/'):
        raise InferenceFailure('Invalid local Ollama endpoint configuration.')
    timeout = max(30,min(1800,int(os.getenv('ANGEL_INFERENCE_TIMEOUT','600'))))
    connection = http.client.HTTPConnection(url.hostname, url.port or 80, timeout=timeout)
    if generation: generation.phase = 'Loading model / processing prompt'
    done = False
    output = False
    response = None
    try:
        if generation: generation.check()
        connection.connect()
        if generation: generation.attach(connection)
        payload = {'model':model,'messages':messages,'stream':True,'keep_alive':os.getenv('ANGEL_KEEP_ALIVE','60m'), 'options':{'num_ctx':4096}}
        connection.request('POST','/api/chat',json.dumps(payload),{'Content-Type':'application/json'})
        response = connection.getresponse()
        if response.status != 200:
            detail = response.read(8192).decode('utf-8','replace')
            try: detail = json.loads(detail).get('error',detail)
            except (ValueError,AttributeError): pass
            raise InferenceFailure(f'Ollama HTTP {response.status}: {str(detail)[:800]}')
        for line in response:
            if generation: generation.check()
            if not line.strip(): continue
            data = json.loads(line)
            if data.get('error'): raise InferenceFailure(str(data['error']))
            msg = data.get('message') or {}
            if generation and msg.get('thinking'): generation.phase = 'Thinking'
            if msg.get('content'):
                output = True
                if generation: generation.phase = 'Generating response'
                yield msg['content']
            if data.get('done') is True:
                done = True
                n = data.get('eval_count') or 0; duration = data.get('eval_duration') or 0
                REGISTRY.metrics({'model':model,'tokens_per_second':round(n*1e9/duration,2) if duration else None,'load_seconds':round((data.get('load_duration') or 0)/1e9,2),'prompt_tokens':data.get('prompt_eval_count'),'generated_tokens':n})
                break
        if generation: generation.check()
        if not done: raise InferenceFailure('Ollama ended the stream before completion.')
        if not output: raise InferenceFailure('Model returned no visible answer. Try a shorter prompt or another local model.')
    except (OSError, http.client.HTTPException, ValueError) as exc:
        if generation: generation.check()
        raise InferenceFailure(f'Ollama transport failed: {exc}') from exc
    finally:
        if response is not None: response.close()
        connection.close()
