// The six built-in RomakaseOS originals. The names, genres and descriptions
// come from games/<slug>/meta.yml. Each capture is public/games/<slug>.webp.

export interface Game {
  slug: string;
  name: string;
  genre: string;
  desc: string;
  /** The description in one short sentence. */
  short: string;
  /** The size of the game, in its own unit. */
  count: string;
  players: string;
  /** Alternative text for the capture. */
  alt: string;
}

export const games: Game[] = [
  {
    slug: 'chicken',
    name: 'Lava Chicken',
    genre: 'Platformer',
    desc: 'Fight across eight wild worlds. Collect magic eggs, unleash Lava Roar and counter a titan twice to win its help.',
    short: 'Collect magic eggs and win over a titan.',
    count: 'Eight worlds',
    players: '1 player',
    alt: 'A chicken flying at a giant horned lava titan',
  },
  {
    slug: 'hyper-zero',
    name: 'Hyper Zero',
    genre: 'Racing',
    desc: 'Drift, boost and blast rivals in a high-speed anti-gravity racer. Play Endless Highway, Grand Prix or Single Race.',
    short: 'Ten worlds of anti-gravity.',
    count: 'Ten worlds',
    players: '1 player',
    alt: 'A red hovercraft racing down a neon track',
  },
  {
    slug: 'omarchy-dash',
    name: 'Omarchy Dash',
    genre: 'Platformer',
    desc: 'Race your own record to bring the last train home. Slow time, ride launch pads and find three tickets for the second ending.',
    short: 'Bring the last train home.',
    count: 'Four stops',
    players: '1 player',
    alt: 'A cube leaping over a train on a bridge at sunset',
  },
  {
    slug: 'neon-drift',
    name: 'Neon Drift',
    genre: 'Shooter',
    desc: 'Guide six ships home. Fire a pulse to clear enemy shots, or chase endless combos in Arcade.',
    short: 'Guide six ships home.',
    count: 'Four boss battles',
    players: '1 player',
    alt: 'A small ship firing at enemies in front of a ringed planet',
  },
  {
    slug: 'maki-stack',
    name: 'Maki Stack',
    genre: 'Puzzle',
    desc: 'Run a sushi bar. Clear rows for customers, earn tips for consecutive clears or chase a high score in Arcade.',
    short: 'Clear rows for customers.',
    count: 'Four shifts',
    players: '1 player',
    alt: 'Falling blocks stacked in front of a sushi bar at night',
  },
  {
    slug: 'duel-tanks',
    name: 'Duel Tanks',
    genre: 'Action',
    desc: 'Escort a water convoy. Reflect enemy shells and break crates, or duel a friend in local versus mode.',
    short: 'Escort a convoy or duel.',
    count: 'Four arenas',
    players: '1 or 2 players',
    alt: 'Two tanks facing off across an arena of crates',
  },
];
