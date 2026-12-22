"""Prepare the checked-in single-file game for streaming on GitHub Pages."""
from base64 import b64decode
from gzip import decompress
from hashlib import sha256
import html
import json
from pathlib import Path
import re
from struct import unpack

ROOT = Path(__file__).resolve().parent
SITE = ROOT / "_site"
URL = "https://johndauphine.github.io/breakwater/"
TITLE = "Breakwater | Play a tactical FPS in your browser"
DESCRIPTION = ("Clear the pier, steal the radar data and escape before reinforcements close in. "
               "A single-player mission for desktop browsers. Bring a keyboard and mouse.")
ALT = "First-person view of a rifle, a burning fuel drum and guards on a coastal radar pier."


def metadata():
    image = (ROOT / "Breakwater-preview.png").read_bytes()
    width, height = unpack(">II", image[16:24])
    if not image.startswith(b"\x89PNG\r\n\x1a\n") or len(image) >= 5_000_000:
        raise ValueError("Expected a preview PNG under 5 MB")
    (SITE / "preview.png").write_bytes(image)
    tags = [f'<title>{html.escape(TITLE)}</title>', f'<link rel="canonical" href="{URL}">']
    for name, value in {
        "description": DESCRIPTION,
        "og:title": TITLE, "og:description": DESCRIPTION, "og:type": "website",
        "og:url": URL, "og:image": URL + "preview.png", "og:image:type": "image/png",
        "og:image:width": str(width), "og:image:height": str(height), "og:image:alt": ALT,
        "twitter:card": "summary_large_image", "twitter:title": TITLE,
        "twitter:description": DESCRIPTION, "twitter:image": URL + "preview.png",
        "twitter:image:alt": ALT,
    }.items():
        attribute = "property" if name.startswith("og:") else "name"
        tags.append(f'<meta {attribute}="{name}" content="{html.escape(value)}">')
    return "\n".join(tags)


def publish():
    SITE.mkdir(exist_ok=True)
    page = (ROOT / "index.html").read_text(encoding="utf-8")
    sizes = json.loads(re.search(r"const config=(\{.*?\});\n", page)[1])["fileSizes"]
    files = {}
    for name, magic in (("index.wasm", b"\0asm"), ("index.pck", b"GDPC")):
        start = page.index(f'<script type="application/octet-stream" id="{name}">')
        data_start = page.index(">", start) + 1
        end = page.index("</script>", data_start)
        compressed = b64decode(page[data_start:end], validate=True)
        decoded = decompress(compressed)
        if not decoded.startswith(magic) or len(decoded) != sizes[name]:
            raise ValueError(f"Invalid release data for {name}")
        filename = f"{name}-{sha256(compressed).hexdigest()[:16]}.bin"
        (SITE / filename).write_bytes(compressed)
        files[name] = filename
        page = page[:start] + page[end + len("</script>"):]
        print(filename, len(compressed), "bytes")

    # The page keeps the original audio worklets, progress tracking and notices.
    # Using .bin avoids relying on server Content-Encoding configuration.
    start = page.index("async function readEmbeddedFile(path)")
    end = page.index("</script>", start)
    loader = """const payloads = """ + json.dumps(files) + """;
async function readEmbeddedFile(path) {
    const file = path.split('/').pop();
    if (!payloads[file]) throw new Error('Unknown game file ' + file);
    const reply = await fetch(payloads[file]);
    if (!reply.ok) throw new Error('Download failed for ' + file + '. Reload to retry.');
    const stream = reply.body.pipeThrough(new DecompressionStream('gzip'));
    const mime = file.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream';
    return new Response(stream, {headers: {'Content-Type': mime}});
}
"""
    page = page[:start] + loader + page[end:]
    if "<title>BREAKWATER</title>" not in page or "readEmbeddedFile(file).then" not in page:
        raise ValueError("Unexpected game loader")
    page = page.replace("<title>BREAKWATER</title>", metadata(), 1)
    if len(page) > 1_000_000 or 'id="licenses"' not in page:
        raise ValueError("Check the game page size and credits")
    (SITE / "index.html").write_text(page, encoding="utf-8")


if __name__ == "__main__":
    publish()
