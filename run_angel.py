"""Alpha Angel AI launcher; loopback by default, container binding by explicit flag."""
import os
from pathlib import Path
import webbrowser
import threading
import argparse
import signal

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--host', choices=['127.0.0.1','0.0.0.0'], default='127.0.0.1')
    parser.add_argument('--port', type=int, default=8765)
    parser.add_argument('--no-browser', action='store_true')
    args = parser.parse_args()
    os.environ.setdefault('ANGEL_DATA_DIR', str(Path.home() / 'Angel_AI_Standalone'))
    os.environ.setdefault('ANGEL_DEFAULT_MODEL', 'llama3.2:3b')
    os.environ.setdefault('ANGEL_OLLAMA_BASE_URL', 'http://127.0.0.1:11434')
    from angel_platform.webui.server import run
    with run(args.host, args.port) as server:
        url = f'http://127.0.0.1:{server.server_address[1]}/'
        print(f'Alpha Angel AI 5.0 Docker Alpha 3.1\n{url}\nData: {os.environ["ANGEL_DATA_DIR"]}\nInference: {os.environ["ANGEL_OLLAMA_BASE_URL"]}\nCtrl+C to stop.', flush=True)
        if not args.no_browser:
            threading.Thread(target=webbrowser.open, args=(url,), daemon=True).start()
        def stop(signum, frame):
            raise KeyboardInterrupt
        signal.signal(signal.SIGTERM, stop)
        try: server.serve_forever()
        except KeyboardInterrupt: pass

if __name__ == '__main__': main()
