import json, urllib.request, urllib.error

def test_standalone_identity_and_retired_routes(angel_client):
    base=angel_client.base_url
    identity=angel_client._request('GET','/api/identity')
    assert identity['build']=='5.0.0-docker-alpha3'
    assert identity['parent_build']=='5.0.0-docker-alpha2'
    for method,path in [('GET','/api/module-web?id=x'),('GET','/api/vault/status'),('POST','/api/action'),('POST','/api/modules/add')]:
        try: angel_client._request(method,path,{} if method=='POST' else None)
        except urllib.error.HTTPError as e: assert e.code==404
        else: raise AssertionError(path)
    req=urllib.request.Request(base+'/api/status',headers={'Origin':'https://example.org'})
    try: urllib.request.urlopen(req)
    except urllib.error.HTTPError as e: assert e.code==403
    else: raise AssertionError('cross origin allowed')

def test_identity_chat_and_command_retirement(angel_client,monkeypatch):
    monkeypatch.setattr(angel_client.server,'ollama_available',lambda:False)
    cid=angel_client.create_conversation()
    assert '5.0.0-docker-alpha3' in angel_client.chat(cid,'What version are you?')
    assert 'does not execute' in angel_client.chat(cid,'run powershell') or 'No commands were executed' in angel_client.chat(cid,'run powershell')
