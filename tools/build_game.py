"""Build the game as ONE self-contained HTML file (double-click to play, no server, no internet).
three.js + addons go into the import map as data: URLs; models from models/manifest.json are embedded as base64.
Usage: python3 tools/build_game.py [out.html]"""
import base64, json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAME = os.path.join(ROOT, "snowfight3d")
LIB = os.path.join(GAME, "lib")
out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "dist", "Shchelkunchik_Snezhnaya_bitva.html")

def read(p): return open(p, encoding="utf-8").read()
def data_js(code): return "data:text/javascript;base64," + base64.b64encode(code.encode("utf-8")).decode("ascii")

utils = read(os.path.join(LIB, "addons", "utils", "BufferGeometryUtils.js"))
gltf = read(os.path.join(LIB, "addons", "loaders", "GLTFLoader.js")).replace(
    "from '../utils/BufferGeometryUtils.js'", "from 'three/addons/utils/BufferGeometryUtils.js'")
imap = {"imports": {
    "three": data_js(read(os.path.join(LIB, "three.module.min.js"))),
    "three/addons/loaders/GLTFLoader.js": data_js(gltf),
    "three/addons/utils/BufferGeometryUtils.js": data_js(utils),
}}

manifest = json.load(open(os.path.join(GAME, "models", "manifest.json")))
models = {k: base64.b64encode(open(os.path.join(GAME, "models", f), "rb").read()).decode("ascii") for k, f in manifest.items()}

html = read(os.path.join(GAME, "index.html"))
old_map = '<script type="importmap">{"imports":{"three":"./lib/three.module.min.js","three/addons/":"./lib/addons/"}}</script>'
assert old_map in html
html = html.replace(old_map, '<script type="importmap">' + json.dumps(imap) + "</script>\n"
                    "<script>window.EMBED_MODELS = " + json.dumps(models) + ";</script>")

old_fetch = 'try { const r = await fetch("models/manifest.json", { cache: "no-store" }); if (r.ok) list = await r.json(); } catch (_) {}'
old_load = "const gl = await loader.loadAsync(url);"
assert old_fetch in html and old_load in html
html = html.replace(old_fetch, "list = Object.fromEntries(Object.keys(window.EMBED_MODELS).map(k => [k, k]));")
html = html.replace(old_load, "const gl = await loader.parseAsync(Uint8Array.from(atob(window.EMBED_MODELS[k]), c => c.charCodeAt(0)).buffer, \"\");")

os.makedirs(os.path.dirname(out), exist_ok=True)
open(out, "w", encoding="utf-8").write(html)
print(f"built {out} ({os.path.getsize(out) / 1048576:.1f} MB)")
