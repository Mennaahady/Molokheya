import {createStore} from './store.js';
import {refresh} from './sync.js';
const limit = process.argv.find(a => a.startsWith('--limit='))?.split('=')[1];
console.log(JSON.stringify(await refresh(await createStore(), {limit: limit ? Number(limit) : Infinity}), null, 2));
