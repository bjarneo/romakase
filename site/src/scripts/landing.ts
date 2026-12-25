// Behaviour of the landing page. The page works without this script: it then
// shows the first system, the first game and the default scheme.

const $ = <T extends HTMLElement = HTMLElement>(id: string) => document.getElementById(id) as T;
const press = (buttons: HTMLButtonElement[], on: (b: HTMLButtonElement) => boolean) =>
  buttons.forEach((b) => b.setAttribute('aria-pressed', String(on(b))));

// --- Systems band -----------------------------------------------------------

const band = $('band');
const slices = Array.from(band.querySelectorAll<HTMLButtonElement>('.slice'));
const wrap = (i: number) => (i + slices.length) % slices.length;
const nameOf = (i: number) => slices[wrap(i)].getAttribute('aria-label')!;
let system = slices.findIndex((s) => s.getAttribute('aria-pressed') === 'true');

const showSystem = (index: number) => {
  system = wrap(index);
  const slice = slices[system];
  press(slices, (s) => s === slice);
  slices.forEach((s, i) => s.classList.toggle('far', Math.abs(i - system) > 2));
  $('sys-name').textContent = nameOf(system);
  $('sys-prev-name').textContent = nameOf(system - 1);
  $('sys-next-name').textContent = nameOf(system + 1);
  $('sys-core').textContent = slice.dataset.core!;
  $('sys-look').textContent = slice.dataset.look!;
  $('sys-scale').textContent = slice.dataset.scale!;
  $('sys-id').textContent = slice.dataset.id!;
};

slices.forEach((s, i) => s.addEventListener('click', () => showSystem(i)));
$('sys-prev').addEventListener('click', () => showSystem(system - 1));
$('sys-next').addEventListener('click', () => showSystem(system + 1));
band.addEventListener('keydown', (e) => {
  const step = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0;
  if (!step) return;
  e.preventDefault();
  showSystem(system + step);
  slices[system].focus({ preventScroll: true });
});

// --- Colour schemes ---------------------------------------------------------

const swatches = Array.from(document.querySelectorAll<HTMLButtonElement>('.swatch'));
const applyScheme = (window as any).__romakaseApply as (id: string) => boolean;
const saved = document.documentElement.dataset.scheme;
if (saved) press(swatches, (b) => b.dataset.scheme === saved);
swatches.forEach((swatch) =>
  swatch.addEventListener('click', () => {
    const id = swatch.dataset.scheme!;
    if (!applyScheme(id)) return;
    press(swatches, (b) => b === swatch);
    try {
      localStorage.setItem('romakase-scheme', id);
    } catch {
      // Private windows can refuse storage. The scheme then lasts for this visit.
    }
  }),
);

// --- Games ------------------------------------------------------------------

const dishes = Array.from(document.querySelectorAll<HTMLButtonElement>('.dish'));
dishes.forEach((dish) =>
  dish.addEventListener('click', () => {
    press(dishes, (d) => d === dish);
    dishes.forEach((d) => {
      $(`game-${d.dataset.game}`).hidden = d !== dish;
    });
  }),
);

// --- Read-only system -------------------------------------------------------

const MESS = ['a package you tried', 'an edited /etc/hosts', 'a stray temp file', 'a broken config'];
const KEEP = ['Lava Chicken save', 'three SNES games', 'Wi-Fi password', 'CRT shader off', 'a screenshot'];
const ram = $('ram');
const share = $('share');
const slabs = $('slabs');
const say = (text: string) => {
  $('slab-status').textContent = text;
};
const addNext = (row: HTMLElement, items: string[]) => {
  const text = items[row.childElementCount];
  if (!text) return false;
  const chip = document.createElement('span');
  chip.className = 'chip';
  chip.textContent = text;
  row.append(chip);
  return true;
};

$('act-mess').addEventListener('click', () =>
  say(addNext(ram, MESS) ? 'That change is in memory only.' : 'Enough mess. Cut the power.'),
);
$('act-save').addEventListener('click', () =>
  say(addNext(share, KEEP) ? 'Saved to your partition.' : 'Everything here is saved already.'),
);
$('act-power').addEventListener('click', () => {
  if (slabs.classList.contains('off')) return;
  slabs.classList.add('off');
  setTimeout(() => ram.replaceChildren(), 320);
  setTimeout(() => {
    slabs.classList.remove('off');
    say(
      `Booted. The system is spotless and your ${share.childElementCount} things are still here. ` +
        'To keep a system change on purpose, run romakase-save-overlay.',
    );
  }, 720);
});

// --- Copy button ------------------------------------------------------------

const copy = $<HTMLButtonElement>('copy');
const copyLabel = copy.textContent;
copy.addEventListener('click', async () => {
  try {
    await navigator.clipboard.writeText(copy.dataset.copy!);
    copy.textContent = 'Copied';
  } catch {
    copy.textContent = 'Select the text to copy';
  }
  setTimeout(() => {
    copy.textContent = copyLabel;
  }, 1800);
});

// --- The cat ----------------------------------------------------------------

const PURRS = ['prrr', 'prrrrrr', 'mrow?', 'zzz'];
const purr = $('purr');
let pets = 0;
let asleep = 0;
$('cat').addEventListener('click', () => {
  purr.textContent = PURRS[pets++ % PURRS.length];
  purr.hidden = false;
  clearTimeout(asleep);
  asleep = window.setTimeout(() => {
    purr.hidden = true;
  }, 1800);
});

// --- Rain -------------------------------------------------------------------
// One canvas pixel is 3 CSS pixels. The rain runs at 25 frames per second and
// stops when the hero is off screen. With reduced motion it is a still picture.

interface Drop { x: number; y: number; len: number; v: number; a: number; end: number }
interface Splash { x: number; y: number; t: number }

const CELL = 3;
const FRAME_MS = 40;
const SLANT = 0.4;
const canvas = $<HTMLCanvasElement>('rain');
const g = canvas.getContext('2d')!;
const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');
let drops: Drop[] = [];
let splashes: Splash[] = [];
let raf = 0;
let last = 0;
let visible = true;

const drop = (w: number, h: number, anywhere: boolean): Drop => ({
  x: Math.random() * (w + h * SLANT),
  y: anywhere ? Math.random() * h : -12,
  len: Math.floor(5 + Math.random() * 9),
  v: 9 + Math.random() * 7,
  a: 0.16 + Math.random() * 0.34,
  end: h * (0.76 + Math.random() * 0.22),
});

const paint = (still: boolean) => {
  const { width: w, height: h } = canvas;
  g.clearRect(0, 0, w, h);
  drops.forEach((d, i) => {
    g.fillStyle = `rgba(176,205,255,${d.a})`;
    for (let k = 0; k < d.len; k++) g.fillRect(Math.round(d.x + k * SLANT), Math.round(d.y - k), 1, 1);
    if (still) return;
    d.y += d.v;
    d.x -= d.v * SLANT;
    if (d.y > d.end) {
      splashes.push({ x: d.x, y: d.end, t: 0 });
      drops[i] = drop(w, h, false);
    }
  });
  splashes = splashes.filter((s) => s.t < 5);
  splashes.forEach((s) => {
    const r = 1 + s.t;
    const x = Math.round(s.x);
    const y = Math.round(s.y);
    g.fillStyle = `rgba(200,220,255,${0.5 - s.t * 0.09})`;
    g.fillRect(x - r, y, 1, 1);
    g.fillRect(x + r, y, 1, 1);
    if (s.t > 1) g.fillRect(x - r + 2, y + 1, Math.max(1, r * 2 - 3), 1);
    s.t++;
  });
};

const loop = (now: number) => {
  raf = requestAnimationFrame(loop);
  if (now - last < FRAME_MS) return;
  last = now;
  paint(false);
};

const run = () => {
  cancelAnimationFrame(raf);
  if (reduced.matches) {
    splashes = [];
    paint(true);
  } else if (visible) {
    raf = requestAnimationFrame(loop);
  }
};

new ResizeObserver(() => {
  const w = Math.ceil(canvas.clientWidth / CELL);
  const h = Math.ceil(canvas.clientHeight / CELL);
  if (!w || !h || (canvas.width === w && canvas.height === h)) return;
  canvas.width = w;
  canvas.height = h;
  drops = Array.from({ length: Math.round((w * h) / 1100) }, () => drop(w, h, true));
  splashes = [];
  run();
}).observe(canvas);
new IntersectionObserver(([entry]) => {
  visible = entry.isIntersecting;
  run();
}).observe(canvas);
reduced.addEventListener('change', run);
