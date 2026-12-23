export type Shader = 'crt' | 'lcd' | 'sharp' | 'native';

export interface System {
  /** Folder name under /userdata/roms/. */
  id: string;
  name: string;
  core: string;
  shader: Shader;
  /** True when the system fills the screen at 4:3. The default is integer scaling. */
  fit?: boolean;
}

// Mirrors the "Supported systems" table in README.md. The array order is the
// order of the band on the landing page.
// Each system except romakase has a scene in public/scenes/<id>.webp.
export const systems: System[] = [
  { id: 'nes', name: 'NES', core: 'nestopia', shader: 'crt' },
  { id: 'gb', name: 'Game Boy', core: 'mgba', shader: 'lcd' },
  { id: 'megadrive', name: 'Mega Drive', core: 'genesis_plus_gx', shader: 'crt' },
  { id: 'pcengine', name: 'PC Engine', core: 'mednafen_pce_fast', shader: 'crt' },
  { id: 'romakase', name: 'Romakase', core: 'love', shader: 'native' },
  { id: 'snes', name: 'Super Nintendo', core: 'snes9x', shader: 'crt' },
  { id: 'n64', name: 'Nintendo 64', core: 'mupen64plus_next', shader: 'sharp', fit: true },
  { id: 'gba', name: 'Game Boy Advance', core: 'mgba', shader: 'lcd' },
  { id: 'mastersystem', name: 'Master System', core: 'genesis_plus_gx', shader: 'crt' },
  { id: 'psx', name: 'PlayStation', core: 'mednafen_psx_hw', shader: 'sharp', fit: true },
  { id: 'dos', name: 'MS-DOS', core: 'dosbox_pure', shader: 'sharp', fit: true },
  { id: 'gamegear', name: 'Game Gear', core: 'genesis_plus_gx', shader: 'lcd' },
  { id: 'c64', name: 'Commodore 64', core: 'vice_x64', shader: 'crt', fit: true },
  { id: 'gbc', name: 'Game Boy Color', core: 'mgba', shader: 'lcd' },
  { id: 'amiga', name: 'Amiga', core: 'puae2021', shader: 'crt', fit: true },
];

export const shaderLook: Record<Shader, string> = {
  crt: 'CRT scanlines',
  lcd: 'LCD subpixel grid',
  sharp: 'Sharp pixels',
  native: 'None, drawn natively',
};
