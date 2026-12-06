"""Pack a Godot web export (no threads) into ONE html file that opens by double-click (file://).
wasm / pck / audio worklets are gzipped + base64-embedded; fetch() and AudioWorklet.addModule() are patched to serve them."""
import base64, gzip, re, sys, os
src, out = sys.argv[1], sys.argv[2]
html = open(os.path.join(src, "index.html"), encoding="utf-8").read()
emb = {}
for n in ["index.wasm", "index.pck", "index.audio.worklet.js", "index.audio.position.worklet.js"]:
    emb[n] = base64.b64encode(gzip.compress(open(os.path.join(src, n), "rb").read(), 9)).decode()
loader = open(os.path.join(src, "index.js"), encoding="utf-8").read()
patch = "const EMB={" + ",".join(f'"{k}":"{v}"' for k, v in emb.items()) + "};\n" + r"""
const _embCache = {};
function _embBlob(n, type) {
  if (!_embCache[n]) {
    const s = atob(EMB[n]); const u = new Uint8Array(s.length);
    for (let i = 0; i < s.length; i++) u[i] = s.charCodeAt(i);
    _embCache[n] = new Response(new Blob([u]).stream().pipeThrough(new DecompressionStream("gzip"))).arrayBuffer()
      .then(b => new Blob([b], { type }));
  }
  return _embCache[n];
}
const _embName = u => String(u && u.url ? u.url : u).split("/").pop().split("?")[0];
const _fetch = window.fetch.bind(window);
window.fetch = function (u, o) {
  const n = _embName(u);
  if (EMB[n]) {
    const type = n.endsWith(".wasm") ? "application/wasm" : n.endsWith(".js") ? "text/javascript" : "application/octet-stream";
    return _embBlob(n, type).then(b => new Response(b, { status: 200, headers: { "Content-Type": type, "Content-Length": String(b.size) } }));
  }
  return _fetch(u, o);
};
if (window.AudioWorklet) {
  const _add = AudioWorklet.prototype.addModule;
  AudioWorklet.prototype.addModule = function (u, o) {
    const n = _embName(u);
    // Safari on file:// refuses blob:null worklet modules (CORS), so fall back to a data: URL
    if (EMB[n]) return _embBlob(n, "text/javascript").then(b => _add.call(this, URL.createObjectURL(b), o)
      .catch(() => b.text().then(t => _add.call(this, "data:text/javascript;base64," + btoa(unescape(encodeURIComponent(t))), o))));
    return _add.call(this, u, o);
  };
}
"""
html = html.replace('<script src="index.js"></script>', "<script>\n" + patch + "</script>\n<script>\n" + loader.replace("</script", "<\\/script") + "\n</script>")
html = re.sub(r'<link[^>]*(index\.icon\.png|apple-touch-icon|index\.png)[^>]*>', '', html)
open(out, "w", encoding="utf-8").write(html)
print(out, round(os.path.getsize(out) / 1e6, 1), "MB")
