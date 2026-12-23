const exportHook = r'''
(() => {
  if (window.__exportHook) return;
  window.__exportHook = true;
  const isFile = (a) => a.hasAttribute('download') && /^(blob|data):/.test(a.href);

  const send = (payload) => ExportChannel.postMessage(JSON.stringify(payload));

  async function exportFile(a) {
    try {
      const name = a.download || 'mokapin.png';
      const blob = await (await fetch(a.href)).blob();
      // Selain gambar akan ditolak aplikasi, jadi isinya tidak perlu dikirim.
      if (!blob.type.startsWith('image/')) return send({ name, mime: blob.type });
      const r = new FileReader();
      r.onload = () => send({
        name, mime: blob.type, data: r.result.split(',')[1]
      });
      r.onerror = () => send({ error: String(r.error) });
      r.readAsDataURL(blob);
    } catch (e) {
      send({ error: String(e) });
    }
  }

  const originalClick = HTMLAnchorElement.prototype.click;
  HTMLAnchorElement.prototype.click = function () {
    isFile(this) ? exportFile(this) : originalClick.call(this);
  };
  document.addEventListener('click', (e) => {
    const a = e.target.closest?.('a[download]');
    if (a && isFile(a)) { e.preventDefault(); exportFile(a); }
  }, true);
})();
''';
