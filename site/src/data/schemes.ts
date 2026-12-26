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

// The scheme of the website. The launcher starts with Romakase. The values in
// src/styles/global.css must match this scheme.
export const defaultScheme = 'retro-82';

// The same palettes in the same order as in packages/romakase-ui/app/config.cpp.
export const schemes: Scheme[] = [
  { id: 'romakase', label: 'Romakase', bg: '#0e1f1b', fg: '#dfe5dc', brightFg: '#f8faf6', darkFg: '#8b9b92', muted: '#3a564d', accent: '#ff6b4a', selection: '#29463e' },
  { id: 'amber-console', label: 'Amber Console', bg: '#100600', fg: '#ff6c0a', brightFg: '#ffa86d', darkFg: '#dd5800', muted: '#dd5800', accent: '#ffa86d', selection: '#542303' },
  { id: 'ayu-dark', label: 'Ayu Dark', bg: '#0b0e14', fg: '#bfbdb6', brightFg: '#d0cfca', darkFg: '#737372', muted: '#515253', accent: '#ffb454', selection: '#253340' },
  { id: 'ayu-mirage', label: 'Ayu Mirage', bg: '#1f2430', fg: '#cccac2', brightFg: '#dad8d2', darkFg: '#838485', muted: '#626569', accent: '#ffcc66', selection: '#343f4c' },
  { id: 'catppuccin', label: 'Catppuccin', bg: '#1e1e2e', fg: '#cdd6f4', brightFg: '#cdd6f4', darkFg: '#6c7086', muted: '#585b70', accent: '#89b4fa', selection: '#45475a' },
  { id: 'darcula', label: 'Darcula', bg: '#2b2b2b', fg: '#acb9c8', brightFg: '#c0cad5', darkFg: '#747c85', muted: '#5c6267', accent: '#ffa657', selection: '#414956' },
  { id: 'dracula', label: 'Dracula', bg: '#282a36', fg: '#f8f8f2', brightFg: '#fafaf6', darkFg: '#a1a1a3', muted: '#797a7f', accent: '#bd93f9', selection: '#44475a' },
  { id: 'ethereal', label: 'Ethereal', bg: '#060b1e', fg: '#ffcead', brightFg: '#ffcead', darkFg: '#6d7db6', muted: '#6d7db6', accent: '#7d82d9', selection: '#252e56' },
  { id: 'ethereal-dark', label: 'Ethereal Dark', bg: '#060b1e', fg: '#ffcead', brightFg: '#ffe3d0', darkFg: '#6d7db6', muted: '#7082bd', accent: '#7d82d9', selection: '#252e56' },
  { id: 'everforest', label: 'Everforest', bg: '#2d353b', fg: '#d3c6aa', brightFg: '#d3c6aa', darkFg: '#777e83', muted: '#475258', accent: '#7fbbb3', selection: '#3d484d' },
  { id: 'evergreen-dark', label: 'Evergreen Dark', bg: '#101913', fg: '#a1af9c', brightFg: '#b9c3b5', darkFg: '#798375', muted: '#4a684a', accent: '#4a9a68', selection: '#28302b' },
  { id: 'fire-goat-dark', label: 'Fire Goat Dark', bg: '#181112', fg: '#f0dfc9', brightFg: '#f4e8d8', darkFg: '#95887c', muted: '#6c6159', accent: '#efc174', selection: '#493131' },
  { id: 'github-dark', label: 'GitHub Dark', bg: '#0d1117', fg: '#e6edf3', brightFg: '#edf2f6', darkFg: '#8b9197', muted: '#62676d', accent: '#58a6ff', selection: '#264466' },
  { id: 'gruvbox', label: 'Gruvbox', bg: '#282828', fg: '#d4be98', brightFg: '#d4be98', darkFg: '#7c6f64', muted: '#665c54', accent: '#7daea3', selection: '#504945' },
  { id: 'hackerman', label: 'Hackerman', bg: '#0b0c16', fg: '#ddf7ff', brightFg: '#ddf7ff', darkFg: '#6a6e95', muted: '#2d3450', accent: '#82fb9c', selection: '#1f253a' },
  { id: 'horizon', label: 'Horizon', bg: '#1c1e26', fg: '#d5d8da', brightFg: '#e0e3e4', darkFg: '#878a8e', muted: '#64676c', accent: '#e95678', selection: '#36394a' },
  { id: 'kanagawa', label: 'Kanagawa', bg: '#1f1f28', fg: '#dcd7ba', brightFg: '#dcd7ba', darkFg: '#727169', muted: '#54546d', accent: '#dcd7ba', selection: '#363646' },
  { id: 'kanagawa-dragon', label: 'Kanagawa Dragon', bg: '#181616', fg: '#c5c9c5', brightFg: '#dcd7ba', darkFg: '#a6a69c', muted: '#625e5a', accent: '#658594', selection: '#282727' },
  { id: 'lumon', label: 'Lumon', bg: '#16242d', fg: '#d6e2ee', brightFg: '#f2fcff', darkFg: '#4d86b0', muted: '#304860', accent: '#8bc9eb', selection: '#243d56' },
  { id: 'material-ocean', label: 'Material Ocean', bg: '#0f111a', fg: '#b2ccd6', brightFg: '#c7dae1', darkFg: '#6e7d87', muted: '#4f5a63', accent: '#89ddff', selection: '#273446' },
  { id: 'matte-black', label: 'Matte Black', bg: '#121212', fg: '#bebebe', brightFg: '#bebebe', darkFg: '#555555', muted: '#333333', accent: '#e68e0d', selection: '#2a2a2a' },
  { id: 'monokai', label: 'Monokai', bg: '#0a1220', fg: '#f0f2f5', brightFg: '#ffffff', darkFg: '#b3bdcc', muted: '#555c65', accent: '#78dce8', selection: '#555c65' },
  { id: 'night-owl', label: 'Night Owl', bg: '#011627', fg: '#d6deeb', brightFg: '#e1e7f0', darkFg: '#7d8a99', muted: '#546473', accent: '#82aaff', selection: '#1d3b53' },
  { id: 'nord', label: 'Nord', bg: '#2e3440', fg: '#e5e9f0', brightFg: '#eceff4', darkFg: '#5e81ac', muted: '#4c566a', accent: '#88c0d0', selection: '#434c5e' },
  { id: 'one-dark', label: 'One Dark', bg: '#282c34', fg: '#b3b9c5', brightFg: '#c2c7d0', darkFg: '#747a85', muted: '#5b606a', accent: '#61afef', selection: '#3e4451' },
  { id: 'palenight', label: 'Palenight', bg: '#292d3e', fg: '#c8d3f5', brightFg: '#d7dff8', darkFg: '#858da8', muted: '#676e85', accent: '#c792ea', selection: '#414863' },
  { id: 'poimandres', label: 'Poimandres', bg: '#1b1e28', fg: '#e4f0fb', brightFg: '#ebf4fc', darkFg: '#9098a2', muted: '#69707a', accent: '#5de4c7', selection: '#303340' },
  { id: 'retro-82', label: 'Retro 82', bg: '#05182e', fg: '#f6dcac', brightFg: '#f6dcac', darkFg: '#3f8f8a', muted: '#2a6b78', accent: '#faa968', selection: '#134e5a' },
  { id: 'ristretto', label: 'Ristretto', bg: '#2c2525', fg: '#e6d9db', brightFg: '#e6d9db', darkFg: '#72696a', muted: '#72696a', accent: '#f38d70', selection: '#403e41' },
  { id: 'romance', label: 'Romance', bg: '#1b111c', fg: '#f6e3e6', brightFg: '#fff5ef', darkFg: '#b993a6', muted: '#a17c91', accent: '#ff8baa', selection: '#53243d' },
  { id: 'rose-pine', label: 'Rosé Pine', bg: '#191724', fg: '#e0def4', brightFg: '#e8e7f7', darkFg: '#8c8a9d', muted: '#676575', accent: '#c4a7e7', selection: '#403d52' },
  { id: 'solarized', label: 'Solarized', bg: '#002b36', fg: '#a9b4b4', brightFg: '#b0baba', darkFg: '#5c757a', muted: '#395960', accent: '#2aa198', selection: '#073642' },
  { id: 'synthwave-84', label: 'SynthWave ’84', bg: '#262335', fg: '#f8f8f2', brightFg: '#fafaf6', darkFg: '#a09fa3', muted: '#78767f', accent: '#ff7edb', selection: '#463465' },
  { id: 'tokyo-night', label: 'Tokyo Night', bg: '#1a1b26', fg: '#a9b1d6', brightFg: '#c0caf5', darkFg: '#5d658e', muted: '#414868', accent: '#7aa2f7', selection: '#292e42' },
  { id: 'trollsk', label: 'Trollsk', bg: '#131918', fg: '#ddd6bf', brightFg: '#f3ead2', darkFg: '#8e9890', muted: '#78837d', accent: '#d6b779', selection: '#354442' },
  { id: 'vantablack', label: 'Vantablack', bg: '#000000', fg: '#ffffff', brightFg: '#ffffff', darkFg: '#5a5a5a', muted: '#7a7a7a', accent: '#8d8d8d', selection: '#1a1a1a' },
  { id: 'zenburn', label: 'Zenburn', bg: '#3f3f3f', fg: '#dcdccc', brightFg: '#e5e5da', darkFg: '#9a9a91', muted: '#7c7c76', accent: '#f0dfaf', selection: '#505550' },
  { id: 'ayu-light', label: 'Ayu Light', bg: '#fafafa', fg: '#475764', brightFg: '#35404a', darkFg: '#899199', muted: '#b5bbc0', accent: '#cb7f14', selection: '#d1e4f0' },
  { id: 'catppuccin-latte', label: 'Catppuccin Latte', bg: '#eff1f5', fg: '#4c4f69', brightFg: '#4c4f69', darkFg: '#868a97', muted: '#acb0be', accent: '#1e66f5', selection: '#ccd0da' },
  { id: 'dayfox', label: 'Dayfox', bg: '#f6f2ee', fg: '#3d2b5a', brightFg: '#2d1f42', darkFg: '#8b7f98', muted: '#aea4b4', accent: '#2848a9', selection: '#e4dcd4' },
  { id: 'ethereal-light', label: 'Ethereal Light', bg: '#fcf7f2', fg: '#212646', brightFg: '#060b1e', darkFg: '#626680', muted: '#8b829d', accent: '#5359a7', selection: '#dedff3' },
  { id: 'everforest-light', label: 'Everforest Light', bg: '#fdf6e3', fg: '#405258', brightFg: '#2f3c40', darkFg: '#888f8b', muted: '#b3b6ad', accent: '#33a077', selection: '#e6e2cc' },
  { id: 'evergreen-light', label: 'Evergreen Light', bg: '#f1f5eb', fg: '#22382d', brightFg: '#192921', darkFg: '#79877d', muted: '#a0aba1', accent: '#276742', selection: '#d1e3cd' },
  { id: 'fire-goat-light', label: 'Fire Goat Light', bg: '#faf3e3', fg: '#382824', brightFg: '#291d1a', darkFg: '#897d74', muted: '#aea499', accent: '#ac3326', selection: '#ead8be' },
  { id: 'flexoki', label: 'Flexoki', bg: '#fffcf0', fg: '#100f0f', brightFg: '#100f0f', darkFg: '#878580', muted: '#b7b5ac', accent: '#205ea6', selection: '#cecdc3' },
  { id: 'github-light', label: 'GitHub Light', bg: '#ffffff', fg: '#1f2328', brightFg: '#171a1d', darkFg: '#7d7f82', muted: '#a8a9ab', accent: '#0969da', selection: '#b6d7fc' },
  { id: 'gruvbox-light', label: 'Gruvbox Light', bg: '#fbf1c7', fg: '#3c3836', brightFg: '#2c2927', darkFg: '#8c8673', muted: '#b1a98e', accent: '#076678', selection: '#ebdab2' },
  { id: 'kanagawa-lotus', label: 'Kanagawa Lotus', bg: '#f1e9d2', fg: '#4b4b59', brightFg: '#43436c', darkFg: '#87867d', muted: '#8a8980', accent: '#4d699b', selection: '#c9cbd1' },
  { id: 'light-owl', label: 'Light Owl', bg: '#fbfbfb', fg: '#403f53', brightFg: '#2f2e3d', darkFg: '#8f8e9a', muted: '#b2b2b9', accent: '#4876d6', selection: '#dce9ef' },
  { id: 'lupine', label: 'Lupine', bg: '#fafafa', fg: '#212121', brightFg: '#000000', darkFg: '#757575', muted: '#9e9e9e', accent: '#3264eb', selection: '#d0d0d0' },
  { id: 'material-lighter', label: 'Material Lighter', bg: '#fafafa', fg: '#44545c', brightFg: '#323d43', darkFg: '#899296', muted: '#b3b9bc', accent: '#397d8e', selection: '#d7e6ed' },
  { id: 'one-light', label: 'One Light', bg: '#fafafa', fg: '#383a42', brightFg: '#292a30', darkFg: '#898b8f', muted: '#aeafb2', accent: '#4078f2', selection: '#d9e4f2' },
  { id: 'papercolor-light', label: 'PaperColor Light', bg: '#eeeeee', fg: '#444444', brightFg: '#323232', darkFg: '#888888', muted: '#acacac', accent: '#005f87', selection: '#d0d0d0' },
  { id: 'rose-pine-dawn', label: 'Rosé Pine Dawn', bg: '#faf4ed', fg: '#534e73', brightFg: '#575279', darkFg: '#8f8a9b', muted: '#cecacd', accent: '#56949f', selection: '#dfdad9' },
  { id: 'solarized-light', label: 'Solarized Light', bg: '#fdf6e3', fg: '#405662', brightFg: '#30414a', darkFg: '#87908f', muted: '#b4b9b2', accent: '#268bd2', selection: '#eee8d5' },
  { id: 'tokyo-night-day', label: 'Tokyo Night Day', bg: '#e1e2e7', fg: '#34446b', brightFg: '#26324e', darkFg: '#777f97', muted: '#9ea4b7', accent: '#2e7de9', selection: '#c4c8da' },
  { id: 'white', label: 'White', bg: '#ffffff', fg: '#000000', brightFg: '#000000', darkFg: '#949494', muted: '#808080', accent: '#6e6e6e', selection: '#c0c0c0' },
];
