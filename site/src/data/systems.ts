export interface System {
  id: string;
  name: string;
  scene: string;
  core: string;
  shader: 'crt' | 'lcd' | 'sharp';
}

// Ring order: the neighbours either side of snes match the approved comp.
export const systems: System[] = [
  { id: 'snes', name: 'Super Nintendo', scene: 'dusk-lake', core: 'snes9x', shader: 'crt' },
  { id: 'megadrive', name: 'Mega Drive', scene: 'ruins', core: 'genesis_plus_gx', shader: 'crt' },
  { id: 'n64', name: 'Nintendo 64', scene: 'snow-cabin', core: 'mupen64plus_next', shader: 'sharp' },
  { id: 'mastersystem', name: 'Master System', scene: 'lighthouse', core: 'genesis_plus_gx', shader: 'crt' },
  { id: 'gb', name: 'Game Boy', scene: 'gb-forest', core: 'mgba', shader: 'lcd' },
  { id: 'gamegear', name: 'Game Gear', scene: 'beach', core: 'genesis_plus_gx', shader: 'lcd' },
  { id: 'pcengine', name: 'PC Engine', scene: 'volcano', core: 'mednafen_pce_fast', shader: 'crt' },
  { id: 'psx', name: 'PlayStation', scene: 'space', core: 'mednafen_psx_hw', shader: 'sharp' },
  { id: 'gba', name: 'Game Boy Advance', scene: 'neon-city', core: 'mgba', shader: 'lcd' },
  { id: 'nes', name: 'Nintendo Entertainment System', scene: 'meadow', core: 'nestopia', shader: 'crt' },
  { id: 'gbc', name: 'Game Boy Color', scene: 'ocean', core: 'mgba', shader: 'lcd' },
];
