export interface System {
  id: string;
  name: string;
  scene: string;
  core: string;
  shader: 'crt' | 'lcd' | 'sharp';
}

// Ring order: the neighbours either side of snes match the approved comp.
export const systems: System[] = [
  { id: 'snes', name: 'Super Nintendo', scene: 'snes', core: 'snes9x', shader: 'crt' },
  { id: 'megadrive', name: 'Mega Drive', scene: 'megadrive', core: 'genesis_plus_gx', shader: 'crt' },
  { id: 'n64', name: 'Nintendo 64', scene: 'n64', core: 'mupen64plus_next', shader: 'sharp' },
  { id: 'mastersystem', name: 'Master System', scene: 'mastersystem', core: 'genesis_plus_gx', shader: 'crt' },
  { id: 'gb', name: 'Game Boy', scene: 'gb', core: 'mgba', shader: 'lcd' },
  { id: 'gamegear', name: 'Game Gear', scene: 'gamegear', core: 'genesis_plus_gx', shader: 'lcd' },
  { id: 'pcengine', name: 'PC Engine', scene: 'pcengine', core: 'mednafen_pce_fast', shader: 'crt' },
  { id: 'psx', name: 'PlayStation', scene: 'psx', core: 'mednafen_psx_hw', shader: 'sharp' },
  { id: 'gba', name: 'Game Boy Advance', scene: 'gba', core: 'mgba', shader: 'lcd' },
  { id: 'nes', name: 'Nintendo Entertainment System', scene: 'nes', core: 'nestopia', shader: 'crt' },
  { id: 'gbc', name: 'Game Boy Color', scene: 'gbc', core: 'mgba', shader: 'lcd' },
];
