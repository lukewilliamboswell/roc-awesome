// Page chrome shared by the directory and the static, pre-highlighted details.
const page = document.documentElement;
const theme = document.querySelector('.theme');
page.dataset.theme = matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
try { page.dataset.theme = localStorage.getItem('roc-theme') || page.dataset.theme; } catch {}
theme.addEventListener('click', () => {
  page.dataset.theme = page.dataset.theme === 'dark' ? 'light' : 'dark';
  try { localStorage.setItem('roc-theme', page.dataset.theme); } catch {}
});

document.addEventListener('click', event => {
  if (event.target.closest('.pages button, .tags button')) {
    document.querySelector('.results')?.scrollIntoView({block: 'start'});
  }
}, true);

document.addEventListener('keydown', event => {
  const input = document.getElementById('search');
  if (input && event.key === '/' && event.target !== input &&
      !event.ctrlKey && !event.altKey && !event.metaKey) {
    event.preventDefault();
    input.focus();
  }
});

for (const button of document.querySelectorAll('.snippet button')) {
  button.addEventListener('click', async () => {
    const code = button.closest('.snippet').querySelector('code');
    try {
      await navigator.clipboard.writeText(code.textContent);
      button.textContent = 'Copied!';
    } catch {
      window.getSelection().selectAllChildren(code);
      button.textContent = 'Selected — copy manually';
    }
    setTimeout(() => { button.textContent = 'Copy code'; }, 2000);
  });
}
