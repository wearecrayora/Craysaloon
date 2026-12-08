// The home page's motion (8 Dec 2026). Lenis smooths the scroll; GSAP's
// ScrollTrigger drives what is tied to it. Every effect here says something:
// the phone changes with the feature being read, the leak cards stack as each
// is answered, the owner panel pans like a tour. Under prefers-reduced-motion
// none of it runs, and the page is complete without it: the feature phone and
// the rail still follow along (IntersectionObserver), without animation.

(() => {
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];

  // ---------------------------------------------------------------------------
  // Features: which one is being read. Works with or without GSAP.
  // ---------------------------------------------------------------------------
  const steps = $$('.fstep');
  const screens = $$('.feat-phone .scr');
  const railItems = $$('.rail li');
  let current = -1;
  let cycleTimer = null;

  function startCycles(i) {
    clearInterval(cycleTimer);
    cycleTimer = null;
    if (reduce) return;
    if (i === 0) {
      // Your brand: the same screen in four salons' colours.
      const scr = $('.feat-phone .s0');
      const sw = $$('.swatch-row i', scr);
      let k = 0;
      const paint = () => {
        sw.forEach((s, j) => s.classList.toggle('on', j === k));
        scr.style.setProperty('--b', getComputedStyle(sw[k]).getPropertyValue('--c').trim());
      };
      paint();
      cycleTimer = setInterval(() => { k = (k + 1) % sw.length; paint(); }, 1600);
    } else if (i === 9) {
      // Three languages: the same reminder, in each.
      const scr = $('.feat-phone .s9');
      let k = 0;
      cycleTimer = setInterval(() => {
        k = (k + 1) % 3;
        $$('[data-l]', scr).forEach((el) => el.classList.toggle('on', el.dataset.l === String(k)));
      }, 1900);
    }
  }

  function setActive(i) {
    if (i === current) return;
    current = i;
    screens.forEach((s) => s.classList.toggle('on', s.dataset.s === String(i)));
    railItems.forEach((li, j) => li.classList.toggle('on', j === i));
    startCycles(i);
  }

  if (steps.length) {
    const io = new IntersectionObserver(
      (entries) => entries.forEach((e) => { if (e.isIntersecting) setActive(Number(e.target.dataset.i)); }),
      { rootMargin: '-45% 0px -45% 0px' },
    );
    steps.forEach((s) => io.observe(s));
  }

  // ---------------------------------------------------------------------------
  // The nav gains a firmer background once the page has moved.
  // ---------------------------------------------------------------------------
  const nav = $('#nav');
  const sentinel = document.createElement('div');
  sentinel.style.cssText = 'position:absolute;top:0;height:40px;width:1px;pointer-events:none';
  document.body.prepend(sentinel);
  new IntersectionObserver(([e]) => nav?.classList.toggle('scrolled', !e.isIntersecting)).observe(sentinel);

  if (reduce || !window.gsap || !window.ScrollTrigger) return;

  const { gsap, ScrollTrigger } = window;
  gsap.registerPlugin(ScrollTrigger);

  // ---------------------------------------------------------------------------
  // Smooth scroll, and anchor links that glide instead of jump.
  // ---------------------------------------------------------------------------
  let lenis = null;
  if (window.Lenis) {
    lenis = new window.Lenis({ lerp: 0.1, wheelMultiplier: 1, smoothWheel: true });
    lenis.on('scroll', ScrollTrigger.update);
    gsap.ticker.add((t) => lenis.raf(t * 1000));
    gsap.ticker.lagSmoothing(0);
    document.addEventListener('click', (ev) => {
      const a = ev.target.closest('a[href^="#"]');
      if (!a) return;
      const id = a.getAttribute('href');
      const target = id.length > 1 && document.querySelector(id);
      if (!target) return;
      ev.preventDefault();
      lenis.scrollTo(target, { offset: -90, duration: 1.3 });
      history.replaceState(null, '', id);
    });
  }

  // ---------------------------------------------------------------------------
  // Hero: the phone sinks and the floating cards drift apart as you leave it.
  // ---------------------------------------------------------------------------
  const heroTl = gsap.timeline({ scrollTrigger: { trigger: '.hero', start: 'top top', end: 'bottom top', scrub: 0.6 } });
  heroTl
    .to('.hero-phone', { y: 120, scale: 0.94, ease: 'none' }, 0)
    .to('.f-l1', { y: -90, x: -30, ease: 'none' }, 0)
    .to('.f-l2', { y: -40, x: -50, ease: 'none' }, 0)
    .to('.f-r1', { y: -110, x: 30, ease: 'none' }, 0)
    .to('.f-r2', { y: -50, x: 50, ease: 'none' }, 0)
    .to('.hero-copy', { y: -60, opacity: 0.2, ease: 'none' }, 0);

  // Floating cards lean toward the pointer, a little.
  if (matchMedia('(pointer: fine)').matches) {
    const stage = $('.hero');
    const floats = $$('.hero .float');
    const qx = floats.map((f) => gsap.quickTo(f, 'rotationY', { duration: 0.8, ease: 'power3' }));
    const qy = floats.map((f) => gsap.quickTo(f, 'rotationX', { duration: 0.8, ease: 'power3' }));
    stage.addEventListener('pointermove', (e) => {
      const r = stage.getBoundingClientRect();
      const px = (e.clientX - r.left) / r.width - 0.5;
      const py = (e.clientY - r.top) / r.height - 0.5;
      qx.forEach((q) => q(px * 14));
      qy.forEach((q) => q(-py * 10));
    });
    gsap.set(floats, { transformPerspective: 700 });

    // Magnetic primary buttons.
    $$('.mag').forEach((b) => {
      const mx = gsap.quickTo(b, 'x', { duration: 0.5, ease: 'power3' });
      const my = gsap.quickTo(b, 'y', { duration: 0.5, ease: 'power3' });
      b.addEventListener('pointermove', (e) => {
        const r = b.getBoundingClientRect();
        mx((e.clientX - r.left - r.width / 2) * 0.25);
        my((e.clientY - r.top - r.height / 2) * 0.35);
      });
      b.addEventListener('pointerleave', () => { mx(0); my(0); });
    });
  }

  // ---------------------------------------------------------------------------
  // Facts: tilted cards straighten as they arrive.
  // ---------------------------------------------------------------------------
  $$('.fact').forEach((f, i) => {
    gsap.fromTo(f, { y: 80 + i * 20, opacity: 0 }, {
      y: 0, opacity: 1, rotate: 0, ease: 'power2.out',
      scrollTrigger: { trigger: '.facts', start: 'top 92%', end: 'top 35%', scrub: 0.8 },
    });
  });

  // ---------------------------------------------------------------------------
  // The marquee is moved by the scroll itself, so it reads as you go.
  // ---------------------------------------------------------------------------
  gsap.fromTo('.mq-row', { xPercent: 0 }, {
    xPercent: -38, ease: 'none',
    scrollTrigger: { trigger: '.words', start: 'top bottom', end: 'bottom top', scrub: 0.4 },
  });

  // ---------------------------------------------------------------------------
  // Generic reveals: headings and cards rise in, once.
  // ---------------------------------------------------------------------------
  ScrollTrigger.batch('[data-reveal]', {
    start: 'top 88%',
    once: true,
    onEnter: (els) => gsap.fromTo(els, { y: 40, opacity: 0 }, { y: 0, opacity: 1, duration: 0.9, ease: 'expo.out', stagger: 0.08 }),
  });
  gsap.set('[data-reveal]', { opacity: 0 });

  // ---------------------------------------------------------------------------
  // Leaks: each answered card steps back as the next one lands on it.
  // ---------------------------------------------------------------------------
  const mmStack = gsap.matchMedia();
  mmStack.add('(min-width: 861px)', () => {
    const cards = $$('.leak');
    cards.forEach((card, i) => {
      if (i === cards.length - 1) return;
      gsap.fromTo(card, { scale: 1, filter: 'brightness(1) saturate(1)' }, {
        scale: 0.93, filter: 'brightness(0.94) saturate(0.7)', ease: 'none',
        scrollTrigger: { trigger: cards[i + 1], start: 'top 85%', end: 'top 20%', scrub: true },
      });
    });
  });

  // The loop chain lights up step by step, walk-in to revenue.
  const loopBits = $$('.loop span');
  ScrollTrigger.create({
    trigger: '.loop', start: 'top 85%', end: 'top 35%', scrub: true,
    onUpdate: (self) => {
      const n = Math.round(self.progress * loopBits.length);
      loopBits.forEach((s, i) => s.classList.toggle('lit', i < n));
    },
  });

  // ---------------------------------------------------------------------------
  // Features: the rail fills as you read through them.
  // ---------------------------------------------------------------------------
  const rail = $('.rail');
  if (rail) {
    ScrollTrigger.create({
      trigger: '.steps', start: 'top center', end: 'bottom center',
      onUpdate: (self) => rail.style.setProperty('--p', self.progress.toFixed(3)),
    });
  }
  gsap.from('.feat-phone', {
    y: 80, opacity: 0, duration: 1.1, ease: 'expo.out',
    scrollTrigger: { trigger: '.feat-grid', start: 'top 80%', once: true },
  });

  // ---------------------------------------------------------------------------
  // Owner panel: a horizontal tour on wide screens; a plain list on phones.
  // ---------------------------------------------------------------------------
  const mm = gsap.matchMedia();
  mm.add('(min-width: 901px)', () => {
    const track = $('.pan-track');
    const distance = () => track.scrollWidth - window.innerWidth;
    gsap.to(track, {
      x: () => -distance(), ease: 'none',
      scrollTrigger: {
        trigger: '.pan', start: 'top top', end: () => `+=${distance()}`,
        pin: true, scrub: 1, invalidateOnRefresh: true, anticipatePin: 1,
      },
    });
  });

  // ---------------------------------------------------------------------------
  // How it works: the dotted line draws itself between the steps.
  // ---------------------------------------------------------------------------
  const path = $('.how-line path');
  if (path) {
    gsap.fromTo(path, { clipPath: 'inset(0 100% 0 0)' }, {
      clipPath: 'inset(0 0% 0 0)', ease: 'none',
      scrollTrigger: { trigger: '.how-track', start: 'top 80%', end: 'top 30%', scrub: true },
    });
  }

  // ---------------------------------------------------------------------------
  // Closing arch: the phone rises out of the horizon.
  // ---------------------------------------------------------------------------
  gsap.from('.arch-phone', {
    y: 220, ease: 'none',
    scrollTrigger: { trigger: '.arch', start: 'top 85%', end: 'center 60%', scrub: 0.6 },
  });
  gsap.from('.a-l, .a-r', {
    y: 60, opacity: 0, stagger: 0.15, duration: 1, ease: 'expo.out',
    scrollTrigger: { trigger: '.arch-stage', start: 'top 85%', once: true },
  });

  // The footer's wordmark settles into place.
  gsap.from('.wordmark', {
    yPercent: 40, opacity: 0.3, ease: 'none',
    scrollTrigger: { trigger: '.foot', start: 'top bottom', end: 'bottom bottom', scrub: 0.5 },
  });

  // Images and fonts change heights; measure again once they are in.
  addEventListener('load', () => ScrollTrigger.refresh());
})();
