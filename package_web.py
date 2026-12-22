"""Build a self-contained Chromium page and a conventional web-host ZIP.
Run after exporting the Web preset in Godot 4.8. No third-party Python packages.
"""
import base64
import gzip
import html
import json
import zipfile
from pathlib import Path

root=Path(__file__).resolve().parent
web=root/'web'
files=['index.html','index.js','index.wasm','index.pck','index.audio.worklet.js',
       'index.audio.position.worklet.js','index.png','Credits.txt','Engine-licenses.txt']
with zipfile.ZipFile(root/'Breakwater-Web.zip','w',zipfile.ZIP_DEFLATED,compresslevel=6) as out:
    for f in files:out.write(web/f,f)
page=(web/'index.html').read_text(encoding='utf8')
engine=(web/'index.js').read_text(encoding='utf8')
assert "return fetch(file).then" in engine and '</script' not in engine.lower()
engine=engine.replace("return fetch(file).then","return readEmbeddedFile(file).then")
# Worklet modules are Blob URLs so the portable version needs no local HTTP server.
prelude=''
for k in ('audio.worklet.js','audio.position.worklet.js'):
    f='index.'+k
    token='return '+chr(96)+chr(36)+'{loadPath}.'+k+chr(96)+';'
    assert token in engine
    mod=json.dumps((web/f).read_text())
    engine=engine.replace(token,'return URL.createObjectURL(new Blob(['+mod+'], {type:"text/javascript"}));')
for f in ('index.wasm','index.pck'):
    data=base64.b64encode(gzip.compress((web/f).read_bytes(),compresslevel=6,mtime=0)).decode('ascii')
    prelude+='<script type="application/octet-stream" id="'+f+'">'+data+'</script>\n'
prelude+='''<script>
async function readEmbeddedFile(path) {
    const file=path.split('/').pop(), el=document.getElementById(file);
    if(!el)throw new Error('Missing file '+file);
    const src=el.textContent;
    const parts=[];
    for(let k=0;k<src.length;k+=262144) {
        const str=atob(src.slice(k,k+262144));
        const view=new Uint8Array(str.length);
        for(let j=0;j<str.length;++j)view[j]=str.charCodeAt(j);
        parts.push(view);
        if(k%8388608===0)await new Promise(r=>setTimeout(r,0));
    }
    const stream=new Blob(parts).stream().pipeThrough(new DecompressionStream('gzip'));
    return new Response(stream, {headers:{'Content-Type':file.endsWith('wasm')?'application/wasm':'application/octet-stream'}});
}
</script>
'''
page=page.replace('<script src="index.js"></script>',prelude+'<script>'+engine+'</script>')
page=page.replace("if(location.protocol==='file:')problem('Open Play Breakwater.cmd in the project folder to start the local server.');","if(!window.DecompressionStream)problem('Open in a recent version of Edge or Chrome.');")
credits='\n'.join((web/name).read_text(encoding='utf8') for name in files[-2:])
page=page.replace('</body>','<pre hidden id="licenses">'+html.escape(credits)+'</pre></body>')
portable=root/'index.html'
portable.write_text(page,encoding='utf8')
print("Portable HTML",portable.stat().st_size,"Web ZIP",(root/'Breakwater-Web.zip').stat().st_size)
