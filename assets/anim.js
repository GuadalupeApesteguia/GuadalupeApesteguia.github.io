// Activa las animaciones de anim.css. Sin JavaScript (o con "reducir movimiento") todo se ve quieto y completo.
(() => {
  if (!matchMedia('(prefers-reduced-motion: no-preference)').matches || !('IntersectionObserver' in window)) return;
  const html = document.documentElement;

  // Orden de aparición dentro de cada grupo (--i), para que entren uno detrás del otro.
  const orden = (sel) => document.querySelectorAll(sel).forEach((el, i) => el.style.setProperty('--i', i));
  orden('.hero .pin');
  orden('.side-tabs .tab');

  // Lo que entra al bajar. Cada grupo numera sus elementos por separado.
  const grupos = [
    '.folder', '.index a', '.projects-head > *', '.about-left > *', '.about-right > div', '.contact-grid > :first-child',
    '.sticker-10', '.footer-line',
    '.cover-text > *', '.main-shot', '.sheet', '.cards .card', '.chips', '.screens h2', '.screen',
    '.palette-wrap', '.swatch', '.result-card', '.next-text', '.next', '.foot',
  ];
  const lista = [];
  for (const sel of grupos) {
    document.querySelectorAll(sel).forEach((el, i) => {
      if (el.closest('.hero')) return;
      if (!el.style.getPropertyValue('--i')) el.style.setProperty('--i', i);
      el.dataset.entra = '';
      lista.push(el);
    });
  }
  // Stickers fuera de la portada: se pegan cuando aparecen.
  document.querySelectorAll('.pin').forEach((el) => {
    if (el.closest('.hero')) return;
    el.style.setProperty('--i', 0);
    el.dataset.entra = '';
    lista.push(el);
  });

  const obs = new IntersectionObserver((entradas) => {
    for (const e of entradas) {
      if (!e.isIntersecting) continue;
      e.target.classList.add('visto');
      obs.unobserve(e.target);
    }
  }, { rootMargin: '0px 0px -8% 0px', threshold: 0.12 });

  html.classList.add('anim');
  lista.forEach((el) => obs.observe(el));
})();
