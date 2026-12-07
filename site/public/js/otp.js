// Segmented code boxes: OTPs and salon codes.
//
// ONE real <input> lies over the boxes, transparent. That is deliberate: six
// separate inputs break SMS autofill (autocomplete="one-time-code" fills one
// field), break paste, and read to a screen reader as six unlabelled fields.
// The boxes are only a picture of the one field's value.
//
// Import this module for its side effect (the listeners) and call codeBoxes()
// to render. A page's own input handler runs after this one, so by then the
// value is already cleaned and cut to length.

const ALNUM = /[^A-HJKMNP-Z2-9]/g; // the join-code alphabet: no I, L, O, 0, 1

/**
 * @param {{ id: string, name?: string, length?: number, value?: string,
 *           kind?: 'digits'|'code', label: string, prefix?: string,
 *           autocomplete?: string, autofocus?: boolean }} o
 */
export function codeBoxes(o) {
  const n = o.length ?? 6;
  const kind = o.kind ?? 'digits';
  const value = clean(o.value ?? '', kind, n);
  const cells = Array.from({ length: n }, (_, i) =>
    `<span class="cell${value[i] ? ' filled' : ''}" aria-hidden="true">${value[i] ? escapeChar(value[i]) : ''}</span>`).join('');
  return `<div class="code-boxes${o.prefix ? ' has-prefix' : ''}">
    ${o.prefix ? `<span class="code-prefix" aria-hidden="true">${o.prefix}</span>` : ''}
    <div class="code-cells" style="--n:${n}">
      <input class="code-real" id="${o.id}" name="${o.name ?? o.id}" data-code-kind="${kind}" data-len="${n}"
        value="${value}" aria-label="${o.label}" spellcheck="false" autocorrect="off"
        ${kind === 'digits'
          ? `inputmode="numeric" pattern="[0-9]*" autocomplete="${o.autocomplete ?? 'one-time-code'}"`
          : `inputmode="text" autocapitalize="characters" autocomplete="${o.autocomplete ?? 'off'}"`}
        ${o.autofocus ? 'autofocus' : ''}>
      ${cells}
    </div>
  </div>`;
}

function clean(raw, kind, n) {
  let v = String(raw);
  if (kind === 'digits') v = v.replace(/\D+/g, '');
  else v = v.toUpperCase().replace(/^\s*CRAY-?/, '').replace(ALNUM, '');
  return v.slice(0, n);
}

function escapeChar(c) {
  return c.replace(/[&<>"']/g, (x) => `&#${x.charCodeAt(0)};`);
}

/** Paint the boxes from the input's value, and mark where the next character goes. */
export function syncCodeBoxes(input) {
  const box = input.closest('.code-cells');
  if (!box) return;
  const kind = input.dataset.codeKind || 'digits';
  // No maxlength on the field: a pasted "CRAY-AB2C3D" or "123 456" would be cut
  // BEFORE it is cleaned. The length is applied here, after.
  const n = Number(input.dataset.len) || 6;
  const v = clean(input.value, kind, n);
  if (input.value !== v) input.value = v;
  const focused = document.activeElement === input;
  box.querySelectorAll('.cell').forEach((cell, i) => {
    cell.textContent = v[i] ?? '';
    cell.classList.toggle('filled', Boolean(v[i]));
    cell.classList.toggle('active', focused && i === Math.min(v.length, n - 1));
  });
  box.classList.toggle('complete', v.length === n);
  // The caret always sits at the end: the boxes are typed left to right.
  if (focused) {
    try { input.setSelectionRange(v.length, v.length); } catch { /* some types refuse */ }
  }
}

const isCode = (t) => t instanceof HTMLInputElement && t.classList.contains('code-real');

// Capture phase: these run before any page's own listener.
document.addEventListener('input', (ev) => { if (isCode(ev.target)) syncCodeBoxes(ev.target); }, true);
document.addEventListener('focusin', (ev) => { if (isCode(ev.target)) syncCodeBoxes(ev.target); }, true);
document.addEventListener('focusout', (ev) => {
  if (isCode(ev.target)) ev.target.closest('.code-cells')?.querySelectorAll('.cell.active')
    .forEach((c) => c.classList.remove('active'));
}, true);
document.addEventListener('click', (ev) => { if (isCode(ev.target)) syncCodeBoxes(ev.target); }, true);
