// Behaviour of the landing page. The page works without this script: it then
// shows the first system, the first scheme and the first shortcut.

import { headOf, slice, type Row } from '../data/launcher';

const $ = <T extends Element = HTMLElement>(id: string) => document.getElementById(id) as unknown as T;
const all = <T extends Element = HTMLElement>(selector: string) => Array.from(document.querySelectorAll<T>(selector));
const press = (buttons: HTMLElement[], on: (b: HTMLElement) => boolean) =>
  buttons.forEach((b) => b.setAttribute('aria-pressed', String(on(b))));

// --- Systems ----------------------------------------------------------------
// The plates, the arrows and the TV select the same system.

interface Shown {
  id: string; name: string; tag: string; core: string; shader: string; look: string; scaling: string; scene: string; alt: string; rows: Row[];
}
const systems: Shown[] = JSON.parse($('systems-data').textContent!);
const plates = all('.plate');
const names = all('[data-sys-name]');
const slices = all('.tv-slice');
const pins = all('.tv-pins i');
const tvRows = all<HTMLButtonElement>('.tv-row');
const handRows = all('.hand-row');
const wrap = (i: number, n = systems.length) => (i + n) % n;
const text = (id: string, value: string) => {
  $(id).textContent = value;
  $(id).hidden = !value;
};
let system = Number(plates.find((p) => p.getAttribute('aria-pressed') === 'true')!.dataset.system);
let game = -1; // the launcher shows the system until the visitor selects a game

const showGame = (index: number) => {
  const s = systems[system];
  game = index < 0 ? -1 : wrap(index, s.rows.length);
  const at = Math.max(game, 0);
  const g = game < 0 ? undefined : s.rows[game];
  const name = g?.name ?? s.name;
  const count = headOf(s.id, s.rows);
  const art = g?.shot ?? s.scene;
  $('tv').classList.toggle('shot', !!g?.shot);
  slices[system].querySelector('img')!.src = art;
  text('tv-title', name);
  $('tv-title').classList.toggle('long', name.length > 14);
  text('tv-desc', g?.desc ?? '');
  text('tv-facts', g?.facts ?? '');
  text('tv-head', g ? s.name : count);
  const hand = $<HTMLImageElement>('hand-scene');
  hand.src = art;
  hand.classList.toggle('shot', !!g?.shot);
  text('hand-title', name);
  $('hand-title').classList.toggle('long', name.length > 11);
  text('hand-facts', g ? (g.facts ?? s.name) : count);
  text('hand-head', s.tag);
  [tvRows, handRows].forEach((rows) =>
    rows.forEach((row, i) => {
      row.hidden = i >= s.rows.length;
      row.lastElementChild!.textContent = s.rows[i]?.name ?? '';
      row.classList.toggle('on', i === at);
    }),
  );
  press(tvRows, (row) => Number(row.dataset.row) === at);
};

const showSystem = (index: number) => {
  slices[system].querySelector('img')!.src = systems[system].scene;
  system = wrap(index);
  const s = systems[system];
  press(plates, (p) => Number(p.dataset.system) === system);
  names.forEach((n) => (n.textContent = s.name));
  $('sys-core').textContent = s.core;
  $('sys-look').textContent = s.look;
  $('sys-dot').className = `dot plate-${s.shader}`;
  $('sys-scale').textContent = s.scaling;
  $('sys-id').textContent = s.id;
  const scene = $<HTMLImageElement>('sys-scene');
  scene.src = s.scene;
  scene.alt = s.alt;
  slices.forEach((el, i) => {
    const d = wrap(i - system + systems.length + 3) - 3;
    const [left, width] = slice(d);
    el.style.setProperty('--x', String(left));
    el.style.setProperty('--w', String(width));
    el.classList.toggle('on', d === 0);
    el.classList.toggle('far', d < -1 || d > 3);
  });
  pins.forEach((pin, i) => pin.classList.toggle('on', i === system));
  $('tv-prev').textContent = systems[wrap(system - 1)].tag;
  $('tv-next').textContent = systems[wrap(system + 1)].tag;
  showGame(-1);
};
plates.forEach((p) => p.addEventListener('click', () => showSystem(Number(p.dataset.system))));
all('[data-step]').forEach((b) => b.addEventListener('click', () => showSystem(system + Number(b.dataset.step))));
slices.forEach((el, i) => el.addEventListener('click', () => i !== system && showSystem(i)));
tvRows.forEach((row, i) => row.addEventListener('click', () => showGame(i)));
// The arrow keys do what the D-pad does, while a button of the TV has the focus.
$('tv').addEventListener('keydown', (e) => {
  const at = Math.max(game, 0);
  if (e.key === 'ArrowLeft') showSystem(system - 1);
  else if (e.key === 'ArrowRight') showSystem(system + 1);
  else if (e.key === 'ArrowUp') showGame(game < 0 ? at : at - 1);
  else if (e.key === 'ArrowDown') showGame(at + 1);
  else return;
  e.preventDefault();
  // The row with the focus can go away with its system.
  if ((document.activeElement as HTMLElement).matches('.tv-row, body')) tvRows[Math.max(game, 0)].focus();
});

// --- The belt ---------------------------------------------------------------

const belt = $('belt');
const toggle = $('belt-toggle');
toggle.addEventListener('click', () => {
  toggle.textContent = belt.classList.toggle('stopped') ? 'Start the belt' : 'Stop the belt';
});
// The browser scrolls the belt to a plate that gets the focus. Undo this when
// the focus leaves, because the loop needs the start position.
belt.addEventListener('focusout', (e) => {
  if (!belt.contains(e.relatedTarget as Node | null) && getComputedStyle(belt).overflowX === 'hidden') belt.scrollLeft = 0;
});

// --- Colour schemes ---------------------------------------------------------
// The section has the inks of the launcher until the visitor picks a scheme.
// After that it uses the scheme of the root, as the other pages do.

const swatches = all('.swatch');
const applyScheme = (window as any).__romakaseApply as (id: string) => boolean;
const showScheme = (id: string) => {
  if (!applyScheme(id)) return false;
  $('hardware').removeAttribute('style');
  press(swatches, (b) => b.dataset.scheme === id);
  return true;
};
try {
  const saved = localStorage.getItem('romakase-scheme');
  if (saved) showScheme(saved);
} catch {
  // Private windows can refuse storage. The scheme then lasts for this visit.
}
swatches.forEach((swatch) =>
  swatch.addEventListener('click', () => {
    const id = swatch.dataset.scheme!;
    if (!showScheme(id)) return;
    try {
      localStorage.setItem('romakase-scheme', id);
    } catch {
      // See above.
    }
  }),
);

// --- Read-only system -------------------------------------------------------

const MESS = ['a package you tried', 'a config edit', 'a tool', 'a log', 'a script', 'a theme'];
const KEEP = ['Lava Chicken save', 'three SNES games', 'a scheme', 'a score', 'a BIOS file', 'a PIN'];
const nigiri = $<SVGElement>('nigiri');
const power = $<HTMLButtonElement>('act-power');
let mess = 2;
let keep = 2;
const say = (text: string) => {
  $('wipe-status').textContent = text;
};
const serve = () => {
  all<SVGElement>('#roe > *').forEach((r, i) => r.classList.toggle('on', i < mess));
  all<SVGElement>('#grains > *').forEach((r, i) => r.classList.toggle('on', i < keep));
  $('ram').textContent = MESS.slice(0, mess).join(', ') || 'Empty. Fresh from the image.';
  $('share').textContent = KEEP.slice(0, keep).join(', ');
};
$('act-mess').addEventListener('click', () => {
  if (mess === MESS.length) return say('Enough mess. Cut the power.');
  mess++;
  serve();
  say('That change sits in memory. The image did not move.');
});
$('act-save').addEventListener('click', () => {
  if (keep === KEEP.length) return say('Everything here is saved already.');
  keep++;
  serve();
  say('Saved to your partition.');
});
power.addEventListener('click', () => {
  if (nigiri.classList.contains('off')) return;
  nigiri.classList.add('off');
  say('Power off.');
  setTimeout(() => {
    mess = 0;
    serve();
    nigiri.classList.remove('off');
    say('Back on. The system is clean and your saves are still there.');
  }, 900);
});

// --- Copy button ------------------------------------------------------------

const copy = $<HTMLButtonElement>('copy');
const copyLabel = copy.textContent;
let copied = 0;
copy.addEventListener('click', async () => {
  try {
    await navigator.clipboard.writeText(copy.dataset.copy!);
    copy.textContent = 'Copied';
  } catch {
    copy.textContent = 'Select the text to copy';
  }
  clearTimeout(copied);
  copied = window.setTimeout(() => {
    copy.textContent = copyLabel;
  }, 2000);
});

// --- Shortcuts --------------------------------------------------------------

const keys = all('[data-show]');
const padKeys = all<SVGElement>('#pad [data-key]');
keys.forEach((k) => {
  const show = () => {
    press(keys, (b) => b === k);
    padKeys.forEach((p) => p.classList.toggle('lit', p.dataset.key === k.dataset.show));
  };
  ['click', 'mouseenter', 'focus'].forEach((type) => k.addEventListener(type, show));
});
