// The geometry and the text of the launcher screens on the landing page. The
// TV is a drawing of the launcher at 1920 by 1080 units, and the handheld one
// at 640 by 480 units. The launcher itself is packages/romakase-ui/app/ui_home.cpp.
import { games } from './games';

export interface Row { name: string; facts?: string; desc?: string; shot?: string }

/** Rows in the list. A longer list scrolls in the launcher. */
export const ROWS = 6;

const originals = ['duel-tanks', 'hyper-zero', 'chicken', 'maki-stack', 'neon-drift', 'omarchy-dash'];
// Free homebrew. A system without an entry shows the place for the games of the player.
const homebrew: Record<string, string[]> = {
  nes: ['240p Test Suite', 'Nova the Squirrel'],
  snes: ['N-Warp Daisakusen', 'Super Boss Gaiden'],
  gbc: ['uCity'],
  gba: ['Anguna'],
  megadrive: ['Miniplanets', 'Old Towers'],
};

export const rowsOf = (id: string, asset: (path: string) => string): Row[] =>
  id === 'romakase'
    ? originals.map((slug) => {
        const g = games.find((game) => game.slug === slug)!;
        return { name: g.name, facts: `${g.genre}, ${g.players}`, desc: g.desc, shot: asset(`games/${slug}.webp`) };
      })
    : (homebrew[id] ?? ['Your games']).map((name) => ({ name }));

/** The line above the list. It names the folder when the list has no homebrew. */
export const headOf = (id: string, rows: Row[]) =>
  id !== 'romakase' && !homebrew[id] ? `roms/${id}` : `${rows.length} ${rows.length === 1 ? 'game' : 'games'}`;

/** Left edge and width of the slice that stands `d` places from the selected system. */
export const slice = (d: number): [number, number] =>
  d === 0 ? [-64, 1180] : d < 0 ? [-242 + (d + 1) * 178, 402] : [1488 + (d - 1) * 178, 402];

/** Left edge of a row on the slant of the accent line, on the TV and on the handheld. */
export const rowLeft = (i: number) => 892 + (840 - i * 104) * (238 / 1080);
export const handRowLeft = (i: number) => 377 - i * 12.35;
