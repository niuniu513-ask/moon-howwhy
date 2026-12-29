// Reproducible end-to-end contract checks for the file/CLI adapter (Node.js stdlib only).
// Run after `moon build cmd/demo cmd/batch --target js`: node scripts/check-cli.mjs
import assert from 'node:assert/strict';
import {spawnSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {readFileSync} from 'node:fs';

const root = fileURLToPath(new URL('../', import.meta.url));
const cli = root + 'scripts/cli.mjs';
let checks = 0;
function run(args = [], input) {
  const child = spawnSync(process.execPath, [cli, ...args], {encoding: 'utf8', input, maxBuffer: 64 * 1024 * 1024});
  assert.equal(child.error, undefined);
  assert.equal(child.signal, null);
  let value;
  try { value = JSON.parse(child.stdout); } catch (error) { throw new Error('adapter must emit one JSON document: ' + child.stdout.slice(0, 300)); }
  return {status: child.status, stderr: child.stderr, value};
}
function expectError(result, status, message) {
  assert.equal(result.status, status);
  assert.deepEqual(result.value, {ok: false, error: message});
  assert.equal(result.stderr, '');
  checks++;
}
function request(token, extra = {}) {
  return {terms: [{coefficient: 1, factors: [token]}], weights: {[token]: 0.375}, ...extra};
}

// 1. Legacy fixtures still produce the documented observations through the adapter.
const basic = run([root + 'examples.json']);
assert.equal(basic.status, 0);
assert.equal(basic.value.ok, true);
assert.equal(basic.value.result.length, 1);
assert.equal(basic.value.result[0].evaluation, 0.5);
assert.equal(basic.value.result[0].probability, 0.375);
checks++;
const extendedText = readFileSync(root + 'extended-examples.json', 'utf8');
const extended = run([], extendedText);
assert.equal(extended.status, 0);
assert.equal(extended.value.ok, true);
const expectedProb = [0.26, 0.26, 0.30000000000000004, 0, 0.184];
extended.value.result.forEach((x, i) => assert.equal(x.probability, expectedProb[i]));
assert.equal(extended.value.result[1].conditional_probability, 0.52);
assert.deepEqual(extended.value.result[2].deletion_plans, [{removed: ['a', 'c'], cost: 3}]);
assert.equal('probability_impacts' in extended.value.result[3], false);
const ranking = extended.value.result[4].inspection_priorities;
assert.deepEqual(ranking.map(x => x.token), ['s1', 'o1', 's2', 'o2']);
[0.52, 0.328, 0.49, 0.235].forEach((x, i) => assert.ok(Math.abs(ranking[i].present - x) < 1e-15));
[0.04, 0.04, 0.15, 0.15].forEach((x, i) => assert.ok(Math.abs(ranking[i].absent - x) < 1e-15));
assert.ok(Math.abs(ranking[0].expected_variance_reduction - 0.048384) < 1e-15);
assert.equal('inspection_priorities' in extended.value.result[0], false);
checks++;

// 2. stdin, exact count boundary, chunking and raw-element preservation under hostile escapes.
const tricky = Array.from({length: 1000}, (_, i) => 't' + i + '\\"\n雪]},');
const many = tricky.map(token => request(token));
const manyText = JSON.stringify(many);
assert.ok(manyText.length > 80000);
const merged = run([], manyText);
assert.equal(merged.status, 0);
assert.equal(merged.value.ok, true);
assert.equal(merged.value.result.length, 1000);
for (let i = 0; i < many.length; i++) {
  const result = merged.value.result[i];
  assert.deepEqual(result.tokens, [tricky[i]]);
  assert.deepEqual(result.polynomial.terms, [{coefficient: 1, factors: [tricky[i]]}]);
  assert.deepEqual(result.witnesses, [[tricky[i]]]);
  assert.equal(result.probability, 0.375);
  assert.equal(result.evaluation, 0.375);
}
checks++;
expectError(run([], JSON.stringify([...many, request('overflow')])), 1, 'batch limit 1000');

// 3. Raw elements reach MoonBit intact: Node's JSON.parse would otherwise erase these duplicates.
const duplicateTop = '[{"terms":[{"coefficient":1,"factors":["a"]}],"weights":{"a":0.5},"weights":{"a":0.5}}]';
expectError(run([], duplicateTop), 1, 'invalid JSON');
const duplicateNested = '[{"terms":[{"coefficient":1,"coefficient":1,"factors":["a"]}],"weights":{"a":0.5}}]';
expectError(run([], duplicateNested), 1, 'invalid JSON');
// An escaped spelling is still the same key after decoding by MoonBit's parser.
const duplicateEscaped = '[{"terms":[{"coefficient":1,"factors":["a"]}],"weights":{"a":0.5,"\\u0061":0.5}}]';
expectError(run([], duplicateEscaped), 1, 'invalid JSON');
const rejectedBatch = JSON.stringify([request('ok'), request('bad', {typo_with_secret_value: 1})]);
expectError(run([], rejectedBatch), 1, 'unknown request field: typo_with_secret_value');
expectError(run([], JSON.stringify([request('bad', {weights: {[('bad')]: 1.5}})])), 1, 'probability outside [0,1]');

// 4. Malformed shapes, missing files and unreadable input fail as one structured response.
expectError(run([], '{"terms":[]}'), 1, 'input must be a JSON array');
expectError(run([], '[{"terms":[]},]'), 1, 'invalid JSON');
expectError(run([], ''), 1, 'invalid JSON');
const missing = run([root + 'scripts/no-such-input.json']);
assert.equal(missing.status, 1);
assert.equal(missing.stderr, '');
assert.deepEqual(Object.keys(missing.value), ['ok', 'error']);
assert.equal(missing.value.ok, false);
assert.ok(missing.value.error.startsWith('cannot read input: '));
checks++;

// 5. A single oversized element is detected before spawning; never split an object across children.
const huge = JSON.stringify([{terms: Array.from({length: 3000}, (_, i) => ({coefficient: 1, factors: ['u' + String(i).padStart(4, '0')]})), weights: {}}]);
assert.ok(huge.length < 1000000);
expectError(run([], huge), 1, 'single request exceeds the command-line transport budget; use process_json directly for larger inputs');
// Surrogate pairs use two UTF-16 code units each. On Windows this payload stays below
// the old code-point estimate's budget yet exceeds the real one; other platforms use
// their larger budget to exercise the same rejection before spawning.
const surrogateToken = '😀'.repeat(process.platform === 'win32' ? 14000 : 60000);
const surrogateRequest = JSON.stringify([request(surrogateToken)]);
assert.ok(surrogateRequest.length < 1000000);
expectError(run([], surrogateRequest), 1, 'single request exceeds the command-line transport budget; use process_json directly for larger inputs');

process.stdout.write(JSON.stringify({status: 'passed', node: process.version, checks}) + '\n');
