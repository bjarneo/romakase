// The six built-in RomakaseOS originals. Names, acts, regions and descriptions
// come from games/<slug>/meta.yml and each game's main.lua, data.lua or wild.lua.
// Scene art is games/<slug>/scene-<n>.png, converted to WebP in public/games/.

export interface Act {
  name: string;
  /** Scene art for this act, when the game ships one. */
  scene?: number;
  /** Boss or detail line, when the game names one. */
  detail?: string;
}

export interface Game {
  slug: string;
  name: string;
  /** Campaign title from the game's own title screen, when it has one. */
  subtitle?: string;
  genre: string;
  players: string;
  desc: string;
  /** One spot colour per box, from the game's own palette. */
  spot: string;
  /** Label above the act list on the back of the box. */
  actsLabel: string;
  acts: Act[];
}

export const games: Game[] = [
  {
    slug: 'thornkeep',
    name: 'Thornkeep',
    genre: 'Open world RPG',
    players: '1',
    desc: 'Live in an open realm seen from above. Master 18 skills, forge gear, cast spells, tame beasts, build a house and travel through thorn arches. Explore eight dungeons and win back six stolen seals.',
    spot: '#9cde66',
    actsLabel: 'One open realm, six lords',
    acts: [
      { name: 'Briar Vale', detail: 'Rowanmere' },
      { name: 'Elder Weald', detail: 'The Stag' },
      { name: 'Copper Pass', detail: 'Cinder Maul' },
      { name: 'Night Fen', detail: 'Widow Wind' },
      { name: 'Frostmark', detail: 'The White Pike' },
      { name: 'Ash Wall', detail: 'Ember Fang' },
      { name: 'The Blight', detail: 'The Hollow King' },
      { name: 'Sunder Isle', detail: 'The dragon' },
    ],
  },
  {
    slug: 'omarchy-dash',
    name: 'Omarchy Dash',
    genre: 'Platformer',
    players: '1',
    desc: 'Race your own record to bring the last train home. Slow time, ride launch pads and restore three stops. Find all three tickets for the second ending.',
    spot: '#bb9af7',
    actsLabel: 'Four stops',
    acts: [
      { name: 'Tokyo Night', scene: 1 },
      { name: 'Jade Canal', scene: 2 },
      { name: 'Ember Bridge', scene: 3 },
      { name: 'The Ghost Line', scene: 4 },
    ],
  },
  {
    slug: 'chicken',
    name: 'Lava Chicken',
    genre: 'Platformer',
    players: '1',
    desc: 'Fight across eight wild worlds. Collect magic eggs and unleash Lava Roar. Counter a titan twice to win its help against the guardian.',
    spot: '#ffc93c',
    actsLabel: 'Eight wild worlds',
    acts: [
      { name: 'Lava Falls', detail: 'Surt' },
      { name: 'Acid Bloom', detail: 'Bog King' },
      { name: 'Jotunheim', detail: 'Hrim' },
      { name: 'Thunder Fjord', detail: 'Nidhogg' },
      { name: 'Trollwood', detail: 'Twin Tusk' },
      { name: 'Hel Gates', detail: 'Hel' },
      { name: 'Rainbow Bridge', detail: 'Rune Guard' },
      { name: 'Ragnarok', detail: 'World Breaker' },
    ],
  },
  {
    slug: 'neon-drift',
    name: 'Neon Drift',
    subtitle: 'The Lighthouse Fleet',
    genre: 'Shooter',
    players: '1',
    desc: 'Guide six ships home through four boss battles. Fire a pulse to clear enemy shots or chase endless combos in Arcade.',
    spot: '#65efed',
    actsLabel: 'Four boss battles',
    acts: [
      { name: 'Lantern', scene: 1 },
      { name: 'Manta', scene: 2 },
      { name: 'Relay', scene: 3 },
      { name: 'Daybreak', scene: 4 },
    ],
  },
  {
    slug: 'maki-stack',
    name: 'Maki Stack',
    subtitle: 'The Midnight Counter',
    genre: 'Puzzle',
    players: '1',
    desc: 'Run a sushi bar through four shifts. Clear rows for customers, earn tips for consecutive clears or chase a high score in Arcade.',
    spot: '#f44b68',
    actsLabel: 'Four shifts',
    acts: [
      { name: 'First Shift', scene: 1 },
      { name: 'Low Tide', scene: 2 },
      { name: 'Festival', scene: 3 },
      { name: 'Snow Day', scene: 4 },
    ],
  },
  {
    slug: 'duel-tanks',
    name: 'Duel Tanks',
    subtitle: 'The Cinder Pass',
    genre: 'Action',
    players: '1–2',
    desc: 'Escort a water convoy through four arenas. Reflect enemy shells, break crates or duel a friend in local versus mode.',
    spot: '#ff925c',
    actsLabel: 'Four arenas',
    acts: [
      { name: 'The Quarry', scene: 1 },
      { name: 'Low Fields', scene: 2 },
      { name: 'Ice Road', scene: 3 },
      { name: 'Cinder Pass', scene: 4 },
    ],
  },
];
