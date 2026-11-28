import os,sys,json,threading,subprocess,tempfile,time,urllib.request,socket
from http.server import ThreadingHTTPServer,BaseHTTPRequestHandler
from pathlib import Path
class Mock(BaseHTTPRequestHandler):
 def do_GET(self):
  self.send_response(200);self.end_headers();self.wfile.write(b'{"models":[{"name":"llama3.2:3b"}]}')
 def do_POST(self):
  obj=json.loads(self.rfile.read(int(self.headers['Content-Length'])));assert obj['model']=='llama3.2:3b'; self.send_response(200);self.end_headers();self.wfile.write(b'{"message":{"content":"Mock inference passed"},"done":true}\n')
 def log_message(self,*a):pass
m=ThreadingHTTPServer(('127.0.0.1',0),Mock);threading.Thread(target=m.serve_forever,daemon=True).start()
with socket.socket() as s:s.bind(('127.0.0.1',0));port=s.getsockname()[1]
base=f'http://127.0.0.1:{port}'
with tempfile.TemporaryDirectory() as d:
 env=dict(os.environ,ANGEL_DATA_DIR=d,ANGEL_OLLAMA_BASE_URL=f'http://127.0.0.1:{m.server_port}',ANGEL_DEFAULT_MODEL='llama3.2:3b')
 def req(path,payload=None):
  r=urllib.request.Request(base+path,data=json.dumps(payload).encode() if payload is not None else None,headers={'Content-Type':'application/json'});return urllib.request.urlopen(r,timeout=10).read()
 def start():
  p=subprocess.Popen([sys.executable,'run_angel.py','--no-browser','--port',str(port)],env=env,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
  for _ in range(100):
   try: req('/api/identity');return p
   except OSError:time.sleep(.05)
  p.terminate();raise RuntimeError('startup failed')
 p=start()
 try:
  assert b'Alpha Angel AI 5.0' in req('/')
  assert json.loads(req('/api/status'))['installed_models']==['llama3.2:3b']
  c=json.loads(req('/api/conversations',{'title':'Persistence test'}))['conversation']['id']
  assert b'Mock inference passed' in req('/api/chat',{'message':'Hello there','conversation_id':c,'model':'llama3.2:3b'})
 finally:p.terminate();p.wait()
 p=start()
 try: assert b'Mock inference passed' in req('/api/conversations/'+c)
 finally:p.terminate();p.wait()
 print('Native launcher, model discovery, mock inference, and persisted conversation after process restart: PASS')
m.shutdown()
