import { defineConfig } from 'vite';

export default defineConfig({
  base: './',
  build: {
    outDir: '../../assets/luma_scene',
    emptyOutDir: true,
    rollupOptions: {
      output: {
        entryFileNames: 'luma-scene.js',
        chunkFileNames: 'chunks/[name]-[hash].js',
        assetFileNames: 'assets/[name]-[hash][extname]',
      },
    },
  },
});
