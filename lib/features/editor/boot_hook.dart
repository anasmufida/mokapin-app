const bootReady = 'ready';

const bootHook = r'''
(() => {
  if (window.__bootHook) return;
  window.__bootHook = true;
  const boot = document.getElementById('boot');
  const send = (value) => BootChannel.postMessage(String(value));
  if (!boot) return send('ready');
  const report = () => send(boot.getAttribute('aria-valuenow'));
  new MutationObserver(report).observe(boot, { attributeFilter: ['aria-valuenow'] });
  new MutationObserver((_, observer) => {
    if (boot.isConnected) return;
    observer.disconnect();
    send('ready');
  }).observe(boot.parentNode, { childList: true });
  report();
})();
''';
