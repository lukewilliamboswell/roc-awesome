// Page chrome shared by the directory and the static, pre-highlighted details.
const page = document.documentElement;
page.dataset.theme = matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
try { page.dataset.theme = localStorage.getItem('roc-theme') || page.dataset.theme; } catch {}
// Give the browser enough height to restore a history entry before Wasm mounts.
const previousY = history.state?.directoryY;
if (previousY > 0) {
  page.style.minHeight = `calc(100vh + ${previousY}px)`;
}

document.addEventListener('DOMContentLoaded', () => {
  document.querySelector('.theme').addEventListener('click', () => {
    page.dataset.theme = page.dataset.theme === 'dark' ? 'light' : 'dark';
    try { localStorage.setItem('roc-theme', page.dataset.theme); } catch {}
  });

  const app = document.getElementById('app');
  if (!app) return;
  // The header lives outside the Signals mount. Follow the same history
  // subscription as Back and Forward without reloading the directory.
  const home = document.querySelector('a.brand');
  home.addEventListener('click', event => {
    if (event.defaultPrevented || event.button !== 0 || event.metaKey || event.ctrlKey ||
        event.shiftKey || event.altKey || !app.querySelector('.directory') ||
        app.hasAttribute('data-roc-failed')) return;

    event.preventDefault();
    if (location.href !== home.href) history.pushState(null, '', home.href);
    // pushState itself doesn't notify history subscribers.
    window.dispatchEvent(new PopStateEvent('popstate', { state: history.state }));
    window.scrollTo(0, 0);
  });

  window.addEventListener('pagehide', () => {
    history.replaceState({ ...history.state, directoryY: window.scrollY }, '');
  });

  // Wait until the new rows exist. Scrolling the old list makes it flash past.
  let jump = false;
  const update = new MutationObserver(() => {
    const results = app.querySelector('.results[aria-busy="false"]');
    if (!results && !app.hasAttribute('data-roc-failed')) return;
    update.disconnect();
    page.style.minHeight = '';
    if (jump && results?.getBoundingClientRect().top < 0) {
      results.scrollIntoView({ block: 'start' });
    }
    jump = false;
  });
  const observe = () => update.observe(app, {
    subtree: true, childList: true, characterData: true, attributes: true,
  });
  if (previousY > 0) observe();
  app.addEventListener('click', event => {
    const tag = event.target.closest('.tags button');
    const current = new URLSearchParams(location.search);
    const changedTag = tag && (current.has('page') || current.get('tag') !== tag.textContent);
    if (changedTag || event.target.closest('.pages button:enabled')) {
      jump = true;
      observe();
    }
  }, true);
});

document.addEventListener('keydown', event => {
  const input = document.getElementById('search');
  if (input && event.key === '/' && !event.target.closest("input, textarea, [contenteditable]") &&
      !event.ctrlKey && !event.altKey && !event.metaKey) {
    event.preventDefault();
    input.focus();
  }
});

document.addEventListener('click', async event => {
  const button = event.target.closest('.snippet button');
  if (!button) return;
  const code = button.closest('.snippet').querySelector('code');
  try {
    await navigator.clipboard.writeText(code.textContent);
    button.textContent = 'Copied!';
  } catch {
    window.getSelection().selectAllChildren(code);
    button.textContent = 'Selected for copying';
  }
  setTimeout(() => { button.textContent = 'Copy code'; }, 2000);
});
