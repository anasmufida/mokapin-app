const themeHook = r'''
(() => {
  if (window.__themeHook) return;
  window.__themeHook = true;
  const root = document.documentElement;
  const send = () => ThemeChannel.postMessage(root.dataset.theme || 'dark');
  new MutationObserver(send).observe(root, { attributeFilter: ['data-theme'] });
  send();
})();
''';
