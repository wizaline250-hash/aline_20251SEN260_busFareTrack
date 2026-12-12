import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// The browser talks to Vite (5173); Vite forwards /api to Express (3001).
// Same origin => the httpOnly login cookie works without any CORS trouble.
export default defineConfig({
  plugins: [react()],
  server: { port: 5173, proxy: { '/api': { target: 'http://localhost:3001', changeOrigin: true } } },
});
