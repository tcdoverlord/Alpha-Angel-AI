"""Local Ollama model management. Never shells out or accepts provider URLs."""
from __future__ import annotations
import json, os, re, threading, urllib.request
from pathlib import Path
from contextlib import contextmanager

_NAME = re.compile(r'[A-Za-z0-9][A-Za-z0-9._/-]*(?::[A-Za-z0-9][A-Za-z0-9._-]*)?\Z')

def local_name(name):
    if not isinstance(name, str) or len(name) > 200 or not _NAME.fullmatch(name) or any(p in ('', '.', '..') for p in name.split('/')):
        raise ValueError('Enter a valid Ollama model name, e.g. llama3.2:3b.')
    if name.lower().endswith((':cloud', '-cloud')) or ':cloud-' in name.lower():
        raise ValueError('Cloud models are disabled in this local-only build.')
    return name

class ModelManager:
    def __init__(self, root, base_url):
        self.root = Path(root)
        self.base = base_url.rstrip('/')
        self.lock = threading.RLock()
        self.job = {'state': 'idle'}
        self.active = {}
        self.path = self.root / 'model_selection.json'
        self.cache_path = self.root / ('model_catalog_native.json' if '11435' in self.base else 'model_catalog_cpu.json')
        self.catalog_cache = []
        try:
            saved = json.loads(self.cache_path.read_text(encoding='utf-8-sig'))
            if isinstance(saved, list): self.catalog_cache = [m for m in saved if isinstance(m, dict) and isinstance(m.get('name'), str) and 'local' in m]
        except (OSError, ValueError, TypeError): pass

    def request(self, endpoint, data=None, method=None, timeout=8):
        req = urllib.request.Request(self.base + endpoint, data=json.dumps(data).encode() if data is not None else None, headers={'Content-Type':'application/json'}, method=method)
        return urllib.request.urlopen(req, timeout=timeout)

    def catalog(self):
        with self.request('/api/tags') as r:
            models = json.load(r)['models']
        if not isinstance(models, list): raise ValueError('Invalid Ollama model catalog')
        result = []
        for row in models:
            if not isinstance(row, dict): continue
            name = row.get('name') or row.get('model')
            if not isinstance(name, str): continue
            details = row.get('details') or {}
            if not isinstance(details, dict): details = {}
            allowed = True
            try: local_name(name)
            except ValueError: allowed = False
            if row.get('remote_model') or row.get('remote_host') or details.get('remote_model') or details.get('remote_host'): allowed = False
            result.append({'name':name, 'size':row.get('size',0), 'digest':row.get('digest',''), 'parameters':details.get('parameter_size',''), 'quantization':details.get('quantization_level',''), 'local':allowed})
        with self.lock:
            self.catalog_cache = result
            try:
                temp = self.cache_path.with_suffix('.tmp')
                temp.write_text(json.dumps(result), encoding='utf-8')
                os.replace(temp, self.cache_path)
            except OSError: pass
        return result

    def selected(self, default):
        with self.lock:
            try: return local_name(json.loads(self.path.read_text(encoding='utf-8'))['model'])
            except (OSError, ValueError, KeyError, TypeError): return local_name(default)

    def select(self, name):
        name = local_name(name)
        with self.lock:
            if self.job['state'] == 'running' or self.active: raise ValueError('Wait for the active generation or model operation to finish.')
            if not any(m['name']==name and m['local'] for m in self.catalog()): raise ValueError('Install the local model first.')
            temp = self.path.with_suffix('.tmp')
            temp.write_text(json.dumps({'model':name}), encoding='utf-8')
            os.replace(temp, self.path)
            return name

    def status(self, default):
        with self.lock: job = dict(self.job)
        try:
            models = self.catalog(); online = True
        except (OSError, ValueError, KeyError, TypeError):
            with self.lock: models=list(self.catalog_cache)
            online=False
        loaded = []
        loaded_details = []
        loaded_known = False
        if online:
            try:
                with self.request('/api/ps') as r:
                    loaded_details = json.load(r).get('models', [])
                    loaded = [m.get('name') or m.get('model') for m in loaded_details]
                    loaded_known = True
            except (OSError, ValueError, KeyError, TypeError): pass
        return {'models':models, 'selected':self.selected(default), 'loaded':loaded, 'loaded_details':loaded_details, 'loaded_known':loaded_known, 'online':online, 'catalog_stale':not online, 'job':job}

    def pull(self, name):
        name = local_name(name)
        with self.lock:
            if self.job['state']=='running': raise ValueError('A model operation is already running.')
            if self.active.get(name): raise ValueError('Wait for active inference before updating this model.')
            self.job = {'state':'running','model':name,'status':'Starting download','completed':0,'total':0}
            threading.Thread(target=self._pull, args=(name,), daemon=True).start()

    def _pull(self, name):
        try:
            success = False
            with self.request('/api/pull', {'model':name,'stream':True}, timeout=180) as r:
                for line in r:
                    if not line.strip(): continue
                    event=json.loads(line)
                    if event.get('error'): raise RuntimeError(event['error'])
                    with self.lock:
                        self.job.update(status=event.get('status','Downloading'), completed=event.get('completed',0),total=event.get('total',0))
                    if event.get('status')=='success': success=True
            if not success: raise RuntimeError('Download ended before Ollama confirmed success.')
            with self.lock: self.job.update(state='success',status='Download completed')
        except Exception as exc:
            with self.lock: self.job.update(state='error',status=str(exc)[:500])

    def remove(self, name, default, confirmation):
        name=local_name(name)
        if confirmation != name: raise ValueError('Explicit model-name confirmation is required.')
        with self.lock:
            if self.job['state']=='running': raise ValueError('Wait for the download to finish.')
            if name==self.selected(default): raise ValueError('Select another model before removing this one.')
            if self.active.get(name): raise ValueError('Wait for active inference before removing this model.')
            if not any(m['name']==name and m['local'] for m in self.catalog()): raise ValueError('Local model is not installed.')
            with self.request('/api/delete', {'model':name}, method='DELETE',timeout=30) as r: r.read()

    @contextmanager
    def inference(self, name):
        name = local_name(name)
        with self.lock:
            if self.job['state'] == 'running' and self.job.get('model') == name:
                raise RuntimeError('Wait for the model download or update to complete.')
            if not any(m['name'] == name and m['local'] for m in self.catalog()):
                raise RuntimeError('The selected local model is not installed or is blocked. Open Model Manager to choose an installed local model.')
            self.active[name] = self.active.get(name, 0) + 1
        try:
            yield
        finally:
            with self.lock:
                self.active[name] -= 1
                if not self.active[name]: del self.active[name]
