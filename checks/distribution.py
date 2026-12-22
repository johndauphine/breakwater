"""Offline checks for the release files. No browser control or executable content."""
from base64 import b64decode
from gzip import decompress
from pathlib import Path
import re, zipfile
root=Path(__file__).resolve().parents[1]
web=root/'web'
with zipfile.ZipFile(root/'Breakwater-Web.zip') as archive:
    assert archive.testzip() is None
    for item in archive.namelist():
        assert archive.read(item)==(web/item).read_bytes(),item
    assert all(x in archive.namelist() for x in ['index.html','index.js','index.pck','index.wasm','index.audio.worklet.js','index.audio.position.worklet.js','Credits.txt','Engine-licenses.txt'])
    print('PASS hosted ZIP with',len(archive.namelist()),'verified entries')
page=(root/'index.html').read_text(encoding='utf8')
for item in ['index.wasm','index.pck']:
    key='id="'+item+'">'
    a=page.index(key)+len(key)
    b=page.index('</script>',a)
    raw=decompress(b64decode(page[a:b],validate=True))
    assert raw==(web/item).read_bytes()
    if item=='index.pck':
        assert all(b'desktop/'+name not in raw for name in (
            b'graphics.gdc',b'benchmark.gdc',b'textures/',b'bounce.res',b'windows.gdshader'
        )), 'Windows content in Web pack'
    print('PASS portable',item,len(raw),'bytes verified')
assert 'return readEmbeddedFile(file).then' in page
assert 'return fetch(file).then' not in page
assert not re.search('<script[^>]* src=',page)
assert 'Godot Engine contributors' in page and 'class="unresolved"' not in page
assert 'window.bwCapture' in page
print('PASS embedded loader and license notices')
