// Loads the same library as WebAssembly. A browser can use this code too, apart from readFile.
// usage: node host.mjs words.wasm
import { readFile } from "node:fs/promises";

const { instance } = await WebAssembly.instantiate(await readFile(process.argv[2]), {});
const lib = instance.exports;
lib.__wasm_call_ctors?.();

// Text has to be copied into the module's own memory before Blood can read it.
function withText(text, use) {
  const bytes = new TextEncoder().encode(text);
  const at = lib.blood_alloc(bytes.length, 16) >>> 0;
  if (at === 0) throw new Error("out of memory");
  new Uint8Array(lib.memory.buffer, at, bytes.length).set(bytes);
  try { return use(at, bytes.length); } finally { lib.blood_free(at, bytes.length); }
}

const text = "a compiled language with effects";
console.log("words:", withText(text, (at, n) => lib.words_count(at, n)));

// A second buffer, for the answer. A u64 arrives in JavaScript as a BigInt.
const [longest, length] = withText(text, (at, n) => withText(" ".repeat(31), (out, max) => {
  const length = Number(lib.words_longest(at, n, out, max));
  return [new TextDecoder().decode(new Uint8Array(lib.memory.buffer, out, Math.min(length, max))), length];
}));
console.log(`longest: ${longest} (${length})`);

// In WebAssembly a trap is an exception. The instance cannot be used after it.
try {
  withText("x", (at) => lib.words_average_length(at, 0));
} catch (error) {
  console.log("average of nothing:", error.constructor.name);
}
