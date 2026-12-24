import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// allowedHosts: the Halo preview reaches the dev server through its own host name.
export default defineConfig({
  plugins: [react()],
  server: { host: '0.0.0.0', port: 5173, strictPort: true, allowedHosts: true },
});
