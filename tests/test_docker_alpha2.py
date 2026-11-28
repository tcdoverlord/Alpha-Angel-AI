import io, json, threading, time, urllib.error
from pathlib import Path
import pytest
from angel_platform.model_manager import ModelManager, local_name

class FakeManager(ModelManager):
    def __init__(self, root):
        super().__init__(root, 'http://ollama:11434')
        self.rows = [dict(name='llama3.2:3b',size=2000000000,details={'parameter_size':'3B','quantization_level':'Q4'}),dict(name='deepseek-r1:8b',size=5200000000),dict(name='cloud-alias:latest',remote_model='remote')]
        self.calls=[]
        self.fail_pull=False
    def request(self, endpoint, data=None, method=None, timeout=5):
        self.calls.append((endpoint,data,method))
        if endpoint=='/api/tags': return io.BytesIO(json.dumps({'models':self.rows}).encode())
        if endpoint=='/api/ps': return io.BytesIO(b'{"models":[{"name":"llama3.2:3b"}]}')
        if endpoint=='/api/pull':
            if self.fail_pull: return io.BytesIO(b'{"status":"pulling","total":100,"completed":50}\n')
            self.rows.append(dict(name=data['model'],size=10))
            return io.BytesIO(b'{"status":"pulling","total":100,"completed":50}\n{"status":"success"}\n')
        if endpoint=='/api/delete':
            assert method=='DELETE'
            self.rows=[r for r in self.rows if r['name']!=data['model']]
            return io.BytesIO(b'')
        raise AssertionError(endpoint)

def wait_job(manager):
    for _ in range(100):
        if manager.job['state']!='running': return manager.job
        time.sleep(.01)
    raise AssertionError('job timeout')

def test_persistence_and_local_catalog(tmp_path):
    m=FakeManager(tmp_path)
    assert m.selected('llama3.2:3b')=='llama3.2:3b'
    assert m.status('llama3.2:3b')['loaded']==['llama3.2:3b']
    assert not m.catalog()[2]['local']
    m.select('deepseek-r1:8b')
    assert FakeManager(tmp_path).selected('llama3.2:3b')=='deepseek-r1:8b'
    for name in ['not-installed:1b','cloud-alias:latest','gemma:cloud','bad name','../bad']:
        with pytest.raises(ValueError): m.select(name)

def test_pull_remove_and_inference_guards(tmp_path):
    m=FakeManager(tmp_path)
    m.pull('test:1b'); assert wait_job(m)['state']=='success'
    assert any(r['name']=='test:1b' for r in m.catalog())
    with pytest.raises(ValueError): m.remove('test:1b','llama3.2:3b','wrong')
    with pytest.raises(ValueError): m.remove('llama3.2:3b','llama3.2:3b','llama3.2:3b')
    with m.inference('test:1b'):
        with pytest.raises(ValueError): m.remove('test:1b','llama3.2:3b','test:1b')
        with pytest.raises(ValueError): m.pull('test:1b')
    m.remove('test:1b','llama3.2:3b','test:1b')
    assert not any(r['name']=='test:1b' for r in m.catalog())
    m.fail_pull=True; m.pull('broken:1b'); assert wait_job(m)['state']=='error'
    with pytest.raises(ValueError): m.pull('model:cloud')
    with pytest.raises(RuntimeError):
        with m.inference('cloud-alias:latest'): pass

def test_model_manager_http_routes(angel_client, monkeypatch, tmp_path):
    m=FakeManager(tmp_path)
    monkeypatch.setattr(angel_client.server,'MODEL_MANAGER',m)
    assert angel_client._request('GET','/api/models')['models'][0]['size']==2000000000
    assert angel_client._request('POST','/api/models/select',{'model':'deepseek-r1:8b'})['selected']=='deepseek-r1:8b'
    assert angel_client._request('GET','/api/identity')['configured_model']=='deepseek-r1:8b'
    for route,payload in [('/api/models/select',{'model':'cloud-alias:latest'}),('/api/models/pull',{'model':'bad:cloud'}),('/api/models/remove',{'model':'llama3.2:3b','confirmation':'wrong'}),('/api/chat',{'message':'hello','model':'bad:cloud'})]:
        with pytest.raises(urllib.error.HTTPError) as e: angel_client._request('POST',route,payload)
        assert e.value.code==400
    angel_client._request('POST','/api/models/pull',{'model':'test:1b'})
    assert wait_job(m)['state']=='success'
    assert angel_client._request('POST','/api/models/remove',{'model':'test:1b','confirmation':'test:1b'})['removed']

def test_backup_validation(tmp_path):
    import sqlite3
    from validate_backup import check
    conn=sqlite3.connect(tmp_path/'memory.sqlite3');conn.execute('create table memory(x)');conn.commit();conn.close()
    assert check(tmp_path)==0
    before=(tmp_path/'memory.sqlite3').read_bytes(); assert check(tmp_path)==0
    assert (tmp_path/'memory.sqlite3').read_bytes()==before

def test_compose_contract():
    root=Path(__file__).resolve().parents[1]
    text=(root/'compose.yaml').read_text()
    assert '127.0.0.1:8765:8765' in text and 'http://ollama:11434' in text
    assert 'external: true' in text and 'OLLAMA_NO_CLOUD' in text
    for filename in ['INSTALL_ANGEL.bat','START_ANGEL.bat','STOP_ANGEL.bat','UPDATE_OLLAMA.bat','BACKUP_ANGEL.bat']:
        text=(root/filename).read_text().lower()
        assert 'docker compose -p alpha-angel-ai' in text and 'down -v' not in text
