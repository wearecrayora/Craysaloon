// Skeleton loading for the pages that fill themselves in after they open: the
// owner's account, the application form and the salon panel (8 Dec 2026).
//
// Drawn with boneyard (vendor/boneyard.min.js, MIT): once a page has shown its
// real content, boneyard's snapshotBones() measures its boxes and they are kept
// in this browser (localStorage). The next time, renderBones() draws those
// boxes while the page loads, so the skeleton is the page's own shape. The
// first visit gets a plain generic shape. Boxes and sizes only: no text, no
// numbers, nothing typed.
//
// Static, never animated (DESIGN.md 7.4: skeletons do not shimmer). Runs as a
// plain script BEFORE the page's own module, so the skeleton is there from the
// first paint; it removes itself the moment real content arrives.

(() => {
  const B = window.Boneyard;
  if (!B) return;
  const STORE = 'cray-bones:v1:';
  const COLOR = '#e8e8f1';
  const MAX_SNAPSHOTS = 4;

  const bone = (w, h, extra = '') =>
    `<div style="width:${w};height:${h}px;border-radius:10px;background:${COLOR};${extra}"></div>`;
  const GENERIC = {
    dash: () =>
      bone('45%', 30, 'margin:8px 0 14px') + bone('70%', 14, 'margin-bottom:28px') +
      [0, 1, 2].map(() => bone('100%', 120, 'margin-bottom:16px;border-radius:16px')).join(''),
    form: () =>
      bone('55%', 28, 'margin:4px 0 12px') + bone('80%', 14, 'margin-bottom:26px') +
      [0, 1, 2, 3].map(() => bone('30%', 12, 'margin-bottom:8px') + bone('100%', 44, 'margin-bottom:18px')).join('') +
      bone('140px', 44, 'margin-top:8px;border-radius:999px'),
    tracker: () => [0, 1, 2, 3, 4, 5, 6, 7].map(() => bone('80%', 16, 'margin:0 0 18px')).join(''),
    panel: () =>
      '<div style="max-width:1100px;margin:0 auto;padding:0 20px">' +
      bone('40%', 30, 'margin:24px 0 18px') +
      [0, 1, 2, 3, 4].map(() => bone('100%', 64, 'margin-bottom:12px;border-radius:14px')).join('') +
      '</div>',
  };

  document.querySelectorAll('[data-bones]').forEach((el) => {
    const bucket = innerWidth >= 760 ? 'wide' : 'narrow';
    const key = `${STORE}${location.pathname.replace(/\/+$/, '') || '/'}#${el.id}:${bucket}`;

    let saved = null;
    try {
      saved = JSON.parse(localStorage.getItem(key) || 'null');
    } catch {
      saved = null;
    }

    const sk = document.createElement('div');
    sk.setAttribute('data-bones-skeleton', '');
    sk.setAttribute('aria-hidden', 'true');
    sk.innerHTML = saved && saved.bones && saved.bones.length
      ? B.renderBones(saved, COLOR, false)
      : (GENERIC[el.dataset.bones] || GENERIC.dash)();
    el.querySelectorAll('[data-bones-placeholder]').forEach((n) => n.remove());
    el.prepend(sk);
    el.setAttribute('aria-busy', 'true');

    let timer = 0;
    let taken = 0;
    const real = () =>
      [...el.children].some((c) => !c.hasAttribute('data-bones-skeleton') && c.tagName !== 'NOSCRIPT');
    new MutationObserver(() => {
      if (!real()) return;
      const left = el.querySelector(':scope > [data-bones-skeleton]');
      if (left) {
        left.remove();
        el.removeAttribute('aria-busy');
      }
      // Measure once the page has settled, for next time.
      clearTimeout(timer);
      if (taken >= MAX_SNAPSHOTS) return;
      timer = setTimeout(() => {
        try {
          const s = B.snapshotBones(el, key, {
            excludeSelectors: ['[data-bones-skeleton]', 'svg', 'noscript', 'script', 'style'],
          });
          if (s.bones.length && s.height > 40) {
            localStorage.setItem(key, JSON.stringify(s));
            taken++;
          }
        } catch {
          // Next visit gets the generic shape. Nothing else depends on this.
        }
      }, 900);
    }).observe(el, { childList: true, subtree: true });
  });
})();
