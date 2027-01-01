import * as bindings from './lmac-threaded.js';
import wasmUrl from './lmac-threaded_bg.wasm?url';
import { startWorker } from './worker-runtime.js';

startWorker(bindings, wasmUrl);
