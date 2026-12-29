// File-based adapter; the MoonBit program performs all JSON decoding and domain calculations.
// Raw array elements are forwarded without re-serialization, so duplicate object keys
// remain visible to the MoonBit parser instead of being silently folded by JSON.parse.
import {readFileSync} from 'node:fs';
import {spawnSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
const root = fileURLToPath(new URL('../', import.meta.url));
const BATCH_PATH = root + '_build/js/debug/build/cmd/batch/batch.js';
const MAX_REQUEST_COUNT = 1000;
const WINDOWS = process.platform === 'win32';
// Leave room for the executable and script path in CreateProcess's 32767-unit command line.
const COMMAND_BUDGET = WINDOWS ? 30000 : 100000;

function fail(message) {
  process.stdout.write(JSON.stringify({ok: false, error: message}) + '\n');
  process.exit(1);
}

let input;
try {
  input = readFileSync(process.argv[2] ?? 0, 'utf8');
} catch (error) {
  fail('cannot read input: ' + error.message);
}

// This parse is only a syntax/type gate and a count check. Its object values are
// discarded: the original element spans below are what MoonBit actually receives.
let parsed;
try {
  parsed = JSON.parse(input);
} catch (error) {
  fail('invalid JSON');
}
if (!Array.isArray(parsed)) fail('input must be a JSON array');
if (parsed.length > MAX_REQUEST_COUNT) fail('batch limit 1000');

// Return exact source spans for the elements of an already syntax-checked array.
function rawElements(text) {
  let i = 0;
  const n = text.length;
  const skipSpace = () => { while (i < n && /\s/.test(text[i])) i++; };
  skipSpace();
  if (text[i] !== '[') throw new Error('input must be a JSON array');
  i++;
  const out = [];
  while (true) {
    skipSpace();
    if (i >= n) throw new Error('unterminated array');
    if (text[i] === ']') break;
    const start = i;
    let depth = 0;
    let inString = false;
    let escaped = false;
    for (; i < n; i++) {
      const ch = text[i];
      if (inString) {
        if (escaped) escaped = false;
        else if (ch === '\\') escaped = true;
        else if (ch === '"') inString = false;
        continue;
      }
      if (ch === '"') { inString = true; continue; }
      if (ch === '{' || ch === '[') { depth++; continue; }
      if (ch === '}' || ch === ']') {
        if (depth === 0) break;
        depth--;
        continue;
      }
      if (ch === ',' && depth === 0) break;
    }
    out.push(text.slice(start, i));
    if (i < n && text[i] === ',') { i++; continue; }
    if (i < n && text[i] === ']') break;
    throw new Error('malformed array element');
  }
  return out;
}

// libuv quotes an argument with backslashes before quotes and closing delimiters.
// Windows counts UTF-16 code units: iterate indexes, not Unicode code points, so a
// surrogate pair contributes two units. Estimate the encoded length before spawn.
function commandCost(arg) {
  if (!WINDOWS) return arg.length;
  let cost = 2;
  let backslashes = 0;
  for (let i = 0; i < arg.length; i++) {
    const ch = arg.charAt(i);
    if (ch === '\\') backslashes++;
    else if (ch === '"') { cost += backslashes + 2; backslashes = 0; }
    else { cost += backslashes + 1; backslashes = 0; }
  }
  return cost + backslashes;
}

let raws;
try { raws = rawElements(input); } catch (error) { fail(error.message); }
if (raws.length !== parsed.length) fail('could not isolate JSON array elements');

const chunks = [];
let current = [];
for (const raw of raws) {
  const candidate = '[' + [...current, raw].join(',') + ']';
  if (commandCost(candidate) <= COMMAND_BUDGET) {
    current.push(raw);
    continue;
  }
  if (current.length === 0) {
    fail('single request exceeds the command-line transport budget; use process_json directly for larger inputs');
  }
  chunks.push('[' + current.join(',') + ']');
  current = [raw];
  if (commandCost('[' + raw + ']') > COMMAND_BUDGET) {
    fail('single request exceeds the command-line transport budget; use process_json directly for larger inputs');
  }
}
if (current.length > 0) chunks.push('[' + current.join(',') + ']');

const merged = [];
for (const chunk of chunks) {
  const child = spawnSync(process.execPath, [BATCH_PATH, chunk], {
    encoding: 'utf8',
    maxBuffer: 32 * 1024 * 1024,
  });
  if (child.error) fail('cannot start MoonBit batch: ' + child.error.message);
  if (child.status !== 0) fail((child.stderr || '').trim() || 'MoonBit batch failed');
  let value;
  try { value = JSON.parse(child.stdout); } catch (error) { fail('invalid response from MoonBit batch'); }
  if (!value || value.ok !== true || !Array.isArray(value.result)) {
    if (value && value.ok === false && typeof value.error === 'string') {
      process.stdout.write(JSON.stringify(value) + '\n');
      process.exit(1);
    }
    fail('invalid response from MoonBit batch');
  }
  merged.push(...value.result);
}
process.stdout.write(JSON.stringify({ok: true, result: merged}, null, 2) + '\n');
