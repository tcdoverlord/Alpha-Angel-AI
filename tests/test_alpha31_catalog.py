import io,json
import pytest
from angel_platform.model_manager import ModelManager

class Backend(ModelManager):
    rows=[{'name':'gemma4:26b','size':18_731_025_629},{'name':'deepseek-r1:8b'},{'name':'llama3.2:3b'},{'name':'deepseek-v4.1-flash:cloud'}]
    offline=False
    def request(self, endpoint, **kwargs):
        if self.offline: raise OSError('temporarily disconnected')
        return io.BytesIO(json.dumps({'models':self.rows if endpoint=='/api/tags' else []}).encode())

def test_catalog_disconnect_restart_reconnect(tmp_path):
    url='http://host.docker.internal:11435'
    m=Backend(tmp_path,url)
    assert len(m.status('gemma4:26b')['models'])==4
    m.select('deepseek-r1:8b')
    m.offline=True
    s=m.status('gemma4:26b')
    assert not s['online'] and s['catalog_stale'] and len(s['models'])==4 and not s['loaded_known']
    with pytest.raises(OSError): m.select('gemma4:26b')
    n=Backend(tmp_path,url);n.offline=True
    assert n.status('gemma4:26b')['selected']=='deepseek-r1:8b'
    assert len(n.status('gemma4:26b')['models'])==4
    n.offline=False;n.rows=[{'name':'gemma4:26b'}]
    s=n.status('gemma4:26b');assert s['online'] and not s['catalog_stale'] and len(s['models'])==1
    assert Backend(tmp_path,'http://ollama:11434').catalog_cache==[]
