import * as bindings from './lmac-single.js';
import wasmUrl from './lmac-single_bg.wasm?url';
import { startWorker } from './worker-runtime.js';

startWorker(bindings, wasmUrl);
