// Deux pages : le jeu (index.html) et la grande carte (atlas.html). En développement, les deux s'ouvrent
// directement : / pour le jeu, /atlas.html pour la carte.
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';

const page = (name) => fileURLToPath(new URL(name, import.meta.url));

export default defineConfig({
  build: {
    rollupOptions: {
      input: {
        main: page('./index.html'),
        atlas: page('./atlas.html'),
      },
    },
  },
});
