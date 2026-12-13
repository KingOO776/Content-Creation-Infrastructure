import {makeProject} from '@motion-canvas/core';
import promo from './scenes/promo?scene';

export default makeProject({
  scenes: [promo],
  settings: {size: {x: 1080, y: 1080}, fps: 30, background: '#0b1220'},
});
