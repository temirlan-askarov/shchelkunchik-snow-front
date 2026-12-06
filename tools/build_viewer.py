"""Build a single self-contained HTML map viewer (opens by double-click, works offline).
Embeds three.js, GLTFLoader, OrbitControls and the map .glb as base64.
Usage: python3 tools/build_viewer.py [path/to/map.glb] [out.html]"""
import base64, json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIB = os.path.join(ROOT, "snowfight3d", "lib")
glb = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "exports", "arena.glb")
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "map-viewer", "shakhtyorsky_dvor.html")

def b64(path):
    with open(path, "rb") as f:
        return base64.b64encode(f.read()).decode("ascii")

src = {
    "three": b64(os.path.join(LIB, "three.module.min.js")),
    "utils": b64(os.path.join(LIB, "addons", "utils", "BufferGeometryUtils.js")),
    "gltf": b64(os.path.join(LIB, "addons", "loaders", "GLTFLoader.js")),
    "orbit": b64(os.path.join(LIB, "addons", "controls", "OrbitControls.js")),
    "glb": b64(glb),
}
tpl = open(os.path.join(ROOT, "tools", "viewer_template.html"), encoding="utf-8").read()
html = tpl.replace("/*__SRC__*/null", json.dumps(src))
os.makedirs(os.path.dirname(out), exist_ok=True)
open(out, "w", encoding="utf-8").write(html)
print(f"built {out} ({os.path.getsize(out) / 1048576:.1f} MB)")
