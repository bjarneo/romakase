import { defineConfig } from 'astro/config';
import tailwindcss from '@tailwindcss/vite';

export default defineConfig({
  site: 'https://bjarneo.github.io',
  base: '/romakase',
  trailingSlash: 'ignore',
  vite: {
    plugins: [tailwindcss()],
  },
});
