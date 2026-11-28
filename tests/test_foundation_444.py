import json
from pathlib import Path
import threading
import urllib.request

from angel_platform.identity import BUILD, BASELINE_COMMIT, identity_answer, identity_record


def test_identity_is_not_an_active_model_claim():
    record = identity_record("custom:7b")
    assert record["build"] == BUILD
    assert len(BASELINE_COMMIT) == 40
    assert record["configured_model"] == "custom:7b"
    assert record["active_model"] is None
    assert record["home_base_chat_provider"] == "Ollama"


def test_exact_identity_questions():
    assert BUILD in identity_answer("What version are you?", "llama3.2:3b")
    assert "custom:7b" in identity_answer("What model are you using?", "custom:7b")
    assert identity_answer("What model are you using for the example code?", "custom:7b") is None
    assert identity_answer("What did I say about your version?", "custom:7b") is None


def test_identity_http_and_chat(monkeypatch):
    from angel_platform.webui import server
    monkeypatch.setattr(server, "ollama_available", lambda: False)
    monkeypatch.setattr(server, "ANGEL_DEFAULT_MODEL", "custom:7b")
    httpd = server.run("127.0.0.1", 0)
    thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    thread.start()
    base = f"http://127.0.0.1:{httpd.server_address[1]}"
    try:
        with urllib.request.urlopen(base + "/api/identity", timeout=10) as response:
            assert json.load(response)["configured_model"] == "custom:7b"
        request = urllib.request.Request(base + "/api/chat", data=json.dumps({"message": "What version are you?"}).encode(), headers={"Content-Type": "application/json"})
        with urllib.request.urlopen(request, timeout=10) as response:
            assert BUILD in response.read().decode()
    finally:
        httpd.shutdown()
        httpd.server_close()
        thread.join(timeout=2)


def test_launchers_do_not_override_dotenv_model():
    root = Path(__file__).resolve().parents[2]
    for filename in ("START_ANGEL.bat", "START_ANGEL_UNIFIED.bat"):
        text = (root / filename).read_text(encoding="utf-8-sig")
        assert 'set "ANGEL_DEFAULT_MODEL=' not in text
    assert 'ANGEL_DEFAULT_MODEL=llama3.2:3b' in (root / '.env.example').read_text()
