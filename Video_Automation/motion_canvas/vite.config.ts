import {defineConfig} from 'vite';
import * as mcMod from '@motion-canvas/vite-plugin';
import * as ffMod from '@motion-canvas/ffmpeg';

// لازم الـ pick ده: الحزمتين بيتحملوا كـ CommonJS في بعض النسخ،
// فممكن يطلعوا {default: fn} أو fn على طول. ده بيغطي الحالتين.
const pick = (m: any): any => {
  const a = m?.default ?? m;
  return typeof a === 'function' ? a : (a?.default ?? a);
};

export default defineConfig({
  plugins: [
    pick(mcMod)({project: './src/project.ts'}),
    pick(ffMod)({output: './output'}),
  ],
  server: {port: 3000, strictPort: true, host: '127.0.0.1'},
});
