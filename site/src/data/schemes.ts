export interface Scheme {
  id: string;
  label: string;
  bg: string;
  fg: string;
  brightFg: string;
  darkFg: string;
  muted: string;
  accent: string;
  selection: string;
}

// The scheme of the website. The launcher starts with Tokyo Night. The values in
// src/styles/global.css must match this scheme.
export const defaultScheme = 'retro-82';

// Mirrors the 12 Omarchy palettes in packages/romakase-ui/app/config.cpp.
export const schemes: Scheme[] = [
  { id: 'tokyo-night', label: 'Tokyo Night', bg: '#1a1b26', fg: '#a9b1d6', brightFg: '#c0caf5', darkFg: '#565f89', muted: '#414868', accent: '#7aa2f7', selection: '#292e42' },
  { id: 'catppuccin', label: 'Catppuccin', bg: '#1e1e2e', fg: '#cdd6f4', brightFg: '#cdd6f4', darkFg: '#6c7086', muted: '#585b70', accent: '#89b4fa', selection: '#45475a' },
  { id: 'gruvbox', label: 'Gruvbox', bg: '#282828', fg: '#d4be98', brightFg: '#d4be98', darkFg: '#7c6f64', muted: '#665c54', accent: '#7daea3', selection: '#504945' },
  { id: 'nord', label: 'Nord', bg: '#2e3440', fg: '#d8dee9', brightFg: '#d8dee9', darkFg: '#667080', muted: '#4c566a', accent: '#81a1c1', selection: '#434c5e' },
  { id: 'everforest', label: 'Everforest', bg: '#2d353b', fg: '#d3c6aa', brightFg: '#d3c6aa', darkFg: '#4f585e', muted: '#475258', accent: '#7fbbb3', selection: '#3d484d' },
  { id: 'kanagawa', label: 'Kanagawa', bg: '#1f1f28', fg: '#dcd7ba', brightFg: '#dcd7ba', darkFg: '#727169', muted: '#54546d', accent: '#dcd7ba', selection: '#363646' },
  { id: 'matte-black', label: 'Matte Black', bg: '#121212', fg: '#bebebe', brightFg: '#bebebe', darkFg: '#555555', muted: '#333333', accent: '#e68e0d', selection: '#2a2a2a' },
  { id: 'ristretto', label: 'Ristretto', bg: '#2c2525', fg: '#e6d9db', brightFg: '#e6d9db', darkFg: '#72696a', muted: '#72696a', accent: '#f38d70', selection: '#403e41' },
  { id: 'retro-82', label: 'Retro 82', bg: '#05182e', fg: '#f6dcac', brightFg: '#f6dcac', darkFg: '#3f8f8a', muted: '#2a6b78', accent: '#faa968', selection: '#134e5a' },
  { id: 'hackerman', label: 'Hackerman', bg: '#0b0c16', fg: '#ddf7ff', brightFg: '#ddf7ff', darkFg: '#6a6e95', muted: '#2d3450', accent: '#82fb9c', selection: '#1f253a' },
  { id: 'lumon', label: 'Lumon', bg: '#16242d', fg: '#d6e2ee', brightFg: '#f2fcff', darkFg: '#4d86b0', muted: '#304860', accent: '#8bc9eb', selection: '#243d56' },
  { id: 'ethereal', label: 'Ethereal', bg: '#060b1e', fg: '#ffcead', brightFg: '#ffcead', darkFg: '#6d7db6', muted: '#6d7db6', accent: '#7d82d9', selection: '#252e56' },
];
