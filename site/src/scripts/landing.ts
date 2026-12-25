// Behaviour of the landing page. The page works without this script: it then
// shows the first system, the first scheme and the first shortcut.

const $ = <T extends Element = HTMLElement>(id: string) => document.getElementById(id) as unknown as T;
const all = <T extends Element = HTMLElement>(selector: string) => Array.from(document.querySelectorAll<T>(selector));
const press = (buttons: HTMLElement[], on: (b: HTMLElement) => boolean) =>
  buttons.forEach((b) => b.setAttribute('aria-pressed', String(on(b))));

// --- Systems ----------------------------------------------------------------
// The plates, the arrows and the TV select the same system.

interface Shown { id: string; name: string; core: string; shader: string; look: string; scaling: string; scene: string; alt: string }
const systems: Shown[] = JSON.parse($('systems-data').textContent!);
const plates = all('.plate');
const names = all('[data-sys-name]');
const slices = all<HTMLImageElement>('#tv-band img');
const wrap = (i: number) => (i + systems.length) % systems.length;
let system = Number(plates.find((p) => p.getAttribute('aria-pressed') === 'true')!.dataset.system);

const showSystem = (index: number) => {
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
  $<HTMLImageElement>('hand-scene').src = s.scene;
  slices.forEach((img, i) => (img.src = systems[wrap(system + i - 2)].scene));
  $('tv-prev').textContent = systems[wrap(system - 1)].name;
  $('tv-next').textContent = systems[wrap(system + 1)].name;
};
plates.forEach((p) => p.addEventListener('click', () => showSystem(Number(p.dataset.system))));
all('[data-step]').forEach((b) => b.addEventListener('click', () => showSystem(system + Number(b.dataset.step))));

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
