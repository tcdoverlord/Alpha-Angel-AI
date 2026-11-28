import json, threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import pytest
from angel_platform.inference_control import Generation, GenerationRegistry, InferenceFailure, Cancelled, stream_chat

class MockOllama(BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def log_message(self,*args): pass
    def do_POST(self):
        self.server.payload=json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        self.server.entered.set()
        if self.server.mode=='stall': self.server.release.wait(8)
        if self.server.mode=='error': body=b'{"error":"not enough memory for model"}';status=500
        elif self.server.mode=='empty': body=b'{"message":{"thinking":"hidden"},"done":true}\n';status=200
        else: body=b'{"message":{"thinking":"hidden"},"done":false}\n{"message":{"content":"Hello "},"done":false}\n{"message":{"content":"Tony"},"done":true,"eval_count":10,"eval_duration":2000000000,"load_duration":1000000000}\n';status=200
        try:
            self.send_response(status);self.send_header('Content-Length',str(len(body)));self.end_headers();self.wfile.write(body)
        except OSError: pass

@pytest.fixture
def ollama_mock():
    server=ThreadingHTTPServer(('127.0.0.1',0),MockOllama)
    server.mode='ok';server.entered=threading.Event();server.release=threading.Event();server.daemon_threads=True
    thread=threading.Thread(target=server.serve_forever,daemon=True);thread.start()
    yield server,f'http://127.0.0.1:{server.server_port}'
    server.release.set();server.shutdown();server.server_close();thread.join(2)

def test_stream_metrics_and_no_thinking_leak(ollama_mock):
    server,url=ollama_mock;gen=Generation('abc','gemma4:26b')
    assert ''.join(stream_chat(url,gen.model,[{'role':'user','content':'hi'}],gen))=='Hello Tony'
    assert server.payload['model']=='gemma4:26b' and server.payload['options']['num_ctx']==4096
    from angel_platform.inference_control import REGISTRY
    assert REGISTRY.last['tokens_per_second']==5 and REGISTRY.last['load_seconds']==1

def test_http_500_preserves_real_error(ollama_mock):
    server,url=ollama_mock;server.mode='error'
    with pytest.raises(InferenceFailure,match='HTTP 500: not enough memory'):list(stream_chat(url,'gemma4:26b',[]))

def test_empty_answer_not_success(ollama_mock):
    server,url=ollama_mock;server.mode='empty'
    with pytest.raises(InferenceFailure,match='no visible answer'):list(stream_chat(url,'gemma4:26b',[]))

def test_cancel_before_headers_unblocks_socket(ollama_mock):
    server,url=ollama_mock;server.mode='stall';gen=Generation('request1','gemma4:26b');errors=[]
    def run():
        try:list(stream_chat(url,gen.model,[],gen))
        except Exception as exc:errors.append(exc)
    thread=threading.Thread(target=run);thread.start()
    assert server.entered.wait(2);assert gen.cancel();thread.join(2)
    assert not thread.is_alive() and isinstance(errors[0],Cancelled)

def test_generation_registry_guards_and_completion():
    registry=GenerationRegistry();g=registry.begin('one','gemma4:26b')
    with pytest.raises(ValueError):registry.begin('two','llama3.2:3b')
    assert not registry.stop('wrong');g.complete();assert not registry.stop('one');registry.finish(g)
    assert registry.snapshot() is None
    h=registry.begin('two','llama3.2:3b');assert registry.stop('two')
    with pytest.raises(Cancelled):h.check()
    registry.finish(h)

def test_weather_and_knowledge_helpers(angel_client,monkeypatch):
    import io
    s=angel_client.server
    assert not s.asks_for_current_weather('Explain Windows training and GPU temperatures')
    assert not s.asks_for_current_weather('Explain how weather works')
    assert s.weather_followup('Indianapolis IN',[{'role':'user','content':'weather in Beech Grove'},{'role':'assistant','content':"I couldn't locate the place for weather"}])=='weather in Indianapolis IN'
    assert s.weather_followup('Indianapolis IN',[{'role':'user','content':'Tell me a joke'}])=='Indianapolis IN'
    assert s._parse_weather_place('beech grove indianapolis in 46107')==('beech grove indianapolis','Indiana','46107')
    def geo(req,timeout=8):
        assert 'name=46107' in req.full_url
        return io.BytesIO(json.dumps({'results':[{'name':'Beech Grove','admin1':'Kentucky','country_code':'US','latitude':0,'longitude':0},{'name':'Beech Grove','admin1':'Indiana','country_code':'US','latitude':39.7,'longitude':-86.1}]}).encode())
    monkeypatch.setattr(s.urllib.request,'urlopen',geo)
    assert s.geocode_weather_place('beech grove indianapolis in 46107')['admin1']=='Indiana'
    hits,context=s.bounded_retrieval([{'title':'Science','source':'k12/science.md','content':'a'*10000} for _ in range(6)])
    assert len(context)<5000 and all(len(x['content'])<=850 for x in hits) and 'k12/science.md' in context

def test_live_chat_cancel_endpoint(angel_client,ollama_mock,monkeypatch,tmp_path):
    from angel_platform.model_manager import ModelManager
    server,url=ollama_mock;server.mode='stall'
    class Manager(ModelManager):
        def catalog(self):return [{'name':'gemma4:26b','local':True}]
    s=angel_client.server;m=Manager(tmp_path,url);m.select('gemma4:26b')
    monkeypatch.setattr(s,'MODEL_MANAGER',m);monkeypatch.setattr(s,'OLLAMA_BASE_URL',url);monkeypatch.setattr(s,'ollama_available',lambda:True)
    cid=angel_client.create_conversation('Cancel test');result=[]
    t=threading.Thread(target=lambda:result.append(angel_client._request('POST','/api/chat',{'message':'hello','conversation_id':cid,'request_id':'cancel-test'})))
    t.start();assert server.entered.wait(8)
    assert angel_client._request('GET','/api/inference/status')['generation']['model']=='gemma4:26b'
    assert angel_client._request('POST','/api/chat/stop',{'request_id':'cancel-test'})['cancelled']
    t.join(5);assert not t.is_alive() and 'Generation stopped' in result[0]
    assert angel_client._request('GET','/api/inference/status')['generation'] is None
    rows=angel_client._request('GET','/api/conversations/'+cid)['messages'];assert not any(r['role']=='assistant' for r in rows)

def test_live_model_switch_and_http_error(angel_client,ollama_mock,monkeypatch,tmp_path):
    from angel_platform.model_manager import ModelManager
    mock,url=ollama_mock
    class Manager(ModelManager):
        def catalog(self):return [{'name':'gemma4:26b','local':True},{'name':'deepseek-r1:8b','local':True}]
    s=angel_client.server;m=Manager(tmp_path,url);m.select('gemma4:26b')
    monkeypatch.setattr(s,'MODEL_MANAGER',m);monkeypatch.setattr(s,'OLLAMA_BASE_URL',url);monkeypatch.setattr(s,'ollama_available',lambda:True)
    cid=angel_client.create_conversation('Live switch test')
    assert 'Hello Tony' in angel_client.chat(cid,'hello');assert mock.payload['model']=='gemma4:26b'
    selection=angel_client._request('POST','/api/models/select',{'model':'deepseek-r1:8b'})
    assert selection['restart_required'] is False and selection['applies']=='next_request'
    assert 'Hello Tony' in angel_client.chat(cid,'hello');assert mock.payload['model']=='deepseek-r1:8b'
    mock.mode='error';answer=angel_client.chat(cid,'hello')
    assert 'HTTP 500: not enough memory' in answer and 'offline mode' not in answer
    assert len([x for x in angel_client._request('GET','/api/conversations/'+cid)['messages'] if x['role']=='assistant'])==2

def test_alpha3_deployment_guards():
    from pathlib import Path
    root=Path(__file__).resolve().parents[1]
    cpu=(root/'compose.yaml').read_text();amd=(root/'compose.amd.yaml').read_text();host=(root/'compose.amd.hostnet.yaml').read_text()
    assert 'OLLAMA_MAX_LOADED_MODELS: "1"' in cpu and 'ANGEL_HOST_MODELS' in cpu
    assert '127.0.0.1:8765:8765' in cpu and '127.0.0.1:8765:8765' in amd
    assert 'http://host.docker.internal:11435' in amd and 'network_mode: host' in host
    assert '"--host", "127.0.0.1"' in host and 'http://127.0.0.1:11435' in host
    for f in (cpu,amd,host):assert 'target: /data' in f and 'ANGEL_HOST_DATA' in f and 'docker.sock' not in f
    launcher=(root/'START_AMD.ps1').read_text();watch=(root/'AMD_DESKTOP_WATCH.ps1').read_text()
    assert "OLLAMA_HOST='127.0.0.1:11435'" in launcher and 'OLLAMA_VULKAN' in launcher
    assert 'StartTime.ToUniversalTime()' in watch and 'ANGEL_BACKEND_MODE=native-amd' in watch
    assert 'Remove-Item' not in launcher.split('if (!(Test-Path')[0]  # no preflight data removal
