"""Serve just the browser build on loopback. No account or internet required."""
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import argparse, webbrowser, urllib.request
from functools import partial
ROOT=Path(__file__).resolve().parent/'web'
PORTABLE=ROOT.parent/'index.html'
class GameFile(SimpleHTTPRequestHandler):
    extensions_map={**SimpleHTTPRequestHandler.extensions_map,'.wasm':'application/wasm','.pck':'application/octet-stream','.js':'text/javascript'}
    def list_directory(self,path):
        self.send_error(404)
    def end_headers(self):
        self.send_header('Cache-Control','no-cache')
        self.send_header('X-Content-Type-Options','nosniff')
        super().end_headers()

class SingleFile(GameFile):
    """Expose only the self-contained game, never the source tree."""
    def send_head(self):
        if self.path.partition('?')[0] not in ('/', '/index.html'):
            self.send_error(404)
            return
        self.send_response(200)
        self.send_header('Content-Type','text/html; charset=utf-8')
        self.send_header('Content-Length',str(PORTABLE.stat().st_size))
        self.end_headers()
        return PORTABLE.open('rb')

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--open',action='store_true')
    p.add_argument('--port',type=int,default=8732)
    p.add_argument('--portable',action='store_true',help='serve the standalone index.html even after an export')
    args=p.parse_args()
    hosted=all((ROOT/name).is_file() for name in ('index.html','index.js','index.wasm','index.pck'))
    handler=SingleFile if args.portable or not hosted else GameFile
    if handler is SingleFile and not PORTABLE.is_file():
        p.error("Restore index.html or rebuild with python build.py.")
    url=f'http://127.0.0.1:{args.port}/'
    try: httpd=ThreadingHTTPServer(('127.0.0.1',args.port),partial(handler,directory=str(ROOT)))
    except OSError:
        with urllib.request.urlopen(url,timeout=2) as response:
            found=b'BREAKWATER' in response.read(65536)
            if not found:raise
        if args.open:webbrowser.open(url)
        raise SystemExit
    print('BREAKWATER is ready at',url,flush=True)
    if args.open:webbrowser.open(url)
    try:httpd.serve_forever()
    except KeyboardInterrupt:pass
    finally:httpd.server_close()
