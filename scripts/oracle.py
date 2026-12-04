"""Independent tests: Counter algebra, Fraction worlds and raw tuple derivations.
Run after moon build --target js. Only Python stdlib + Node are needed.
"""
from collections import Counter
from fractions import Fraction as F
from itertools import product
from pathlib import Path
import json, os, random, subprocess

ROOT = Path(__file__).resolve().parents[1]
MOON = os.environ.get('MOON_BIN', 'moon')
rng = random.Random(20261204)
requests, expected = [], []
for _ in range(240):
    names = list('abcde')[:rng.randrange(1, 6)]
    terms = [dict(coefficient=rng.randrange(4), factors=[rng.choice(names) for _ in range(rng.randrange(5))])
             for _ in range(rng.randrange(10))]
    weights = {n: F(rng.randrange(5), 4) for n in names}
    poly = Counter()
    for t in terms:
        poly[tuple(sorted(t['factors']))] += t['coefficient']
    poly = {k: v for k, v in poly.items() if v}
    value = F(0)
    for factors, coefficient in poly.items():
        term = F(coefficient)
        for x in factors:
            term *= weights[x]
        value += term
    # Enumerate assignments, interpret polynomial as existence of a derivation.
    prob = F(0)
    for bits in product([0, 1], repeat=len(names)):
        present = {n for n, bit in zip(names, bits) if bit}
        if any(set(k) <= present for k in poly):
            mass = F(1)
            for n, bit in zip(names, bits):
                mass *= weights[n] if bit else 1 - weights[n]
            prob += mass
    supports = set(map(frozenset, poly))
    minimal = {s for s in supports if not any(t < s for t in supports)}
    requests.append(dict(terms=terms, weights={k: float(v) for k, v in weights.items()}))
    expected.append((poly, value, prob, minimal))

for start in range(0, len(requests), 8):
    raw = subprocess.check_output(['node', str(ROOT / '_build/js/debug/build/cmd/batch/batch.js'),
                                   json.dumps(requests[start:start+8], separators=(',', ':'))], text=True)
    response = json.loads(raw)
    assert response['ok'], response
    for index, result in enumerate(response['result'], start):
        poly, value, prob, minimal = expected[index]
        actual = {tuple(t['factors']): t['coefficient'] for t in result['polynomial']['terms']}
        assert actual == poly, (index, actual, poly)
        assert abs(result['evaluation'] - float(value)) < 1e-10, index
        assert abs(result['probability'] - float(prob)) < 1e-10, index
        assert set(map(frozenset, result['witnesses'])) == minimal, index

# Generate raw relational query expectations independently: enumerate every pair
# of original source rows, not already-merged annotated input relations.
def mb(value):
    return json.dumps(value, ensure_ascii=True)

tests = []
for case in range(80):
    left = [[str(rng.randrange(3)), rng.choice(['A', 'B'])] for _ in range(rng.randrange(1, 7))]
    right = [[str(rng.randrange(3)), rng.choice(['X', 'Y'])] for _ in range(rng.randrange(1, 6))]
    lt = [f'l{i}' for i in range(len(left))]
    rt = [f'r{i}' for i in range(len(right))]
    expected_rows = {}
    for i, a in enumerate(left):
        for j, b in enumerate(right):
            if a[0] == b[0]:
                key = (a[1], b[1])
                expected_rows.setdefault(key, Counter())[tuple(sorted([lt[i], rt[j]]))] += 1
    rows = []
    for key, poly in sorted(expected_rows.items()):
        terms = ','.join('{ coefficient: %d, factors: %s }' % (v, mb(k)) for k, v in sorted(poly.items()))
        rows.append('{ cells: %s, annotation: { terms: [%s] } }' % (mb(key), terms))
    tests.append('''///|
test "oracle raw derivation case %d" {
  let a = source(["k", "v"], %s, %s).unwrap()
  let b = source(["k", "w"], %s, %s).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [%s]).unwrap()
  assert_true(actual == expected)
}
''' % (case, mb(left), mb(lt), mb(right), mb(rt), ','.join(rows)))
(ROOT / 'oracle_generated_wbtest.mbt').write_text('\n'.join(tests), encoding='utf-8')
# Keep the generated fixtures in canonical format so `moon fmt --check` stays green
# after regenerating them; formatting is a separate toolchain concern, not a test.
try:
    subprocess.run([MOON, 'fmt'], cwd=ROOT, check=True, stdout=subprocess.DEVNULL)
except (OSError, subprocess.CalledProcessError) as exc:
    print('warning: could not run moon fmt on generated tests:', exc)

report = dict(seed=20261204, polynomial_world_cases=len(requests), assertions=len(requests)*4,
              generated_raw_relation_cases=80, status='passed; run moon test for generated cases')
(ROOT / 'docs/oracle-results.json').write_text(json.dumps(report, indent=2)+'\n')
print(json.dumps(report))
