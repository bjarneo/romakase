export type Shader = 'crt' | 'lcd' | 'sharp' | 'native';

export interface System {
  /** Folder name under /userdata/roms/. */
  id: string;
  name: string;
  /** A shorter name for the neighbours on the launcher screen. */
  tag?: string;
  core: string;
  shader: Shader;
  /** True when the system fills the screen at 4:3. The default is integer scaling. */
  fit?: boolean;
  /** Width and height of the console on its plate, in CSS pixels. */
  plate: [number, number];
}

// Mirrors the "Supported systems" table in README.md. The array order is the
// order of the plates on the landing page.
// Each system except romakase has a scene in public/scenes/<id>.webp and a
// console without its background in public/plates/<id>.webp.
export const systems: System[] = [
  { id: 'nes', name: 'NES', core: 'nestopia', shader: 'crt', plate: [250, 150] },
  { id: 'gb', name: 'Game Boy', core: 'mgba', shader: 'lcd', plate: [180, 206] },
  { id: 'megadrive', name: 'Mega Drive', core: 'genesis_plus_gx', shader: 'crt', plate: [250, 150] },
  { id: 'pcengine', name: 'PC Engine', core: 'mednafen_pce_fast', shader: 'crt', plate: [240, 150] },
  { id: 'romakase', name: 'Romakase', core: 'love', shader: 'native', plate: [234, 96] },
  { id: 'snes', name: 'Super Nintendo', tag: 'SNES', core: 'snes9x', shader: 'crt', plate: [256, 150] },
  { id: 'n64', name: 'Nintendo 64', tag: 'N64', core: 'mupen64plus_next', shader: 'sharp', fit: true, plate: [236, 170] },
  { id: 'gba', name: 'Game Boy Advance', tag: 'GBA', core: 'mgba', shader: 'lcd', plate: [226, 150] },
  { id: 'mastersystem', name: 'Master System', tag: 'SMS', core: 'genesis_plus_gx', shader: 'crt', plate: [250, 150] },
  { id: 'psx', name: 'PlayStation', core: 'mednafen_psx_hw', shader: 'sharp', fit: true, plate: [240, 170] },
  { id: 'dos', name: 'MS-DOS', core: 'dosbox_pure', shader: 'sharp', fit: true, plate: [230, 210] },
  { id: 'gamegear', name: 'Game Gear', core: 'genesis_plus_gx', shader: 'lcd', plate: [226, 150] },
  { id: 'c64', name: 'Commodore 64', tag: 'C64', core: 'vice_x64', shader: 'crt', fit: true, plate: [256, 150] },
  { id: 'gbc', name: 'Game Boy Color', tag: 'GBC', core: 'mgba', shader: 'lcd', plate: [180, 206] },
  { id: 'amiga', name: 'Amiga', core: 'puae2021', shader: 'crt', fit: true, plate: [256, 150] },
];

export const shaderLook: Record<Shader, string> = {
  crt: 'CRT scanlines',
  lcd: 'LCD subpixel grid',
  sharp: 'Sharp pixels',
  native: 'None, drawn natively',
};
