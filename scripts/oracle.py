"""Independent tests: Counter algebra, Fraction worlds and raw tuple derivations.
Run after moon build --target js. Only Python stdlib + Node are needed.
"""
from collections import Counter
from fractions import Fraction as F
from itertools import combinations, product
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
    max_deletions = len(requests) % (len(names) + 1)
    active_names = sorted(set().union(*supports))
    # Enumerate every candidate and keep the sets with no sufficient proper subset.
    sufficient = [set(tokens) for size in range(max_deletions + 1)
                  for tokens in combinations(active_names, size)
                  if all(set(tokens) & support for support in supports)]
    deletion_plans = [sorted(candidate) for candidate in sufficient
                      if not any(other < candidate for other in sufficient)]
    deletion_plans.sort(key=lambda plan: (len(plan), plan))
    requests.append(dict(terms=terms, weights={k: float(v) for k, v in weights.items()},
                         max_deletions=max_deletions))
    expected.append((poly, value, prob, minimal, deletion_plans))

for start in range(0, len(requests), 8):
    raw = subprocess.check_output(['node', str(ROOT / '_build/js/debug/build/cmd/batch/batch.js'),
                                   json.dumps(requests[start:start+8], separators=(',', ':'))], text=True)
    response = json.loads(raw)
    assert response['ok'], response
    for index, result in enumerate(response['result'], start):
        poly, value, prob, minimal, deletion_plans = expected[index]
        actual = {tuple(t['factors']): t['coefficient'] for t in result['polynomial']['terms']}
        assert actual == poly, (index, actual, poly)
        assert abs(result['evaluation'] - float(value)) < 1e-10, index
        assert abs(result['probability'] - float(prob)) < 1e-10, index
        assert set(map(frozenset, result['witnesses'])) == minimal, index
        assert result['minimal_deletions'] == deletion_plans, index

# Larger >16-token cases with an independent closed form: disjoint components
# factor, so P(at least one) = 1 - product(1 - P(component)).
closed_requests, closed_expected = [], []
for n in [17, 32, 64, 128, 256]:
    terms = [dict(coefficient=1 + i % 3, factors=[f'u{i}']) for i in range(n)]
    weights = {f'u{i}': F((i * 7) % 9 + 1, 10) for i in range(n)}
    miss = F(1)
    for p in weights.values():
        miss *= 1 - p
    closed_requests.append(dict(terms=terms, weights={k: float(v) for k, v in weights.items()}))
    closed_expected.append((1 - miss, sorted(weights)))
for m in [9, 17, 32, 64, 128]:
    terms, weights = [], {}
    for i in range(m):
        a, b = f'a{i}', f'b{i}'
        weights[a] = F(i % 7 + 1, 10)
        weights[b] = F((i * 3) % 7 + 1, 10)
        # Repeated a in every third term is idempotent for existence semantics.
        factors = [a, b, a] if i % 3 == 0 else [a, b]
        terms.append(dict(coefficient=1 + i % 2, factors=factors))
    miss = F(1)
    for i in range(m):
        miss *= 1 - weights[f'a{i}'] * weights[f'b{i}']
    closed_requests.append(dict(terms=terms, weights={k: float(v) for k, v in weights.items()}))
    closed_expected.append((1 - miss, sorted(weights)))
for index, (request, (expected_prob, expected_names)) in enumerate(zip(closed_requests, closed_expected)):
    raw = subprocess.check_output(['node', str(ROOT / '_build/js/debug/build/cmd/batch/batch.js'),
                                   json.dumps([request], separators=(',', ':'))], text=True)
    response = json.loads(raw)
    assert response['ok'], response
    result = response['result'][0]
    assert result['tokens'] == expected_names, index
    assert abs(result['probability'] - float(expected_prob)) < 1e-10, index

# Independent variance-reduction oracle. For each hypothetical observation in a
# world table, compare the remaining-variance reduction with E[Var(R)|E]. This
# uses conditional world enumeration, not the library's compiled model counter.
irng = random.Random(20261229)
def inspect_world(names, supports, weights, evidence):
    total = F(0)
    event = F(0)
    for bits in product([0, 1], repeat=len(names)):
        assignment = {n: bool(bit) for n, bit in zip(names, bits)}
        if any(assignment[k] != v for k, v in evidence.items()):
            continue
        mass = F(1)
        for name in names:
            mass *= weights[name] if assignment[name] else 1 - weights[name]
        total += mass
        if any(s <= {n for n in names if assignment[n]} for s in supports):
            event += mass
    return None if total == 0 else (event / total, total)
inspection_requests, inspection_expected, inspection_comparisons = [], [], 0
for _ in range(48):
    names = list('abcde')[:irng.randrange(2, 6)]
    supports = list(dict.fromkeys(frozenset(irng.choice(names) for _ in range(irng.randrange(1, 4)))
                                 for _ in range(irng.randrange(1, 6))))
    names = sorted(set().union(*supports))
    weights = {n: F(irng.randrange(11), 10) for n in names}
    evidence = {n: bool(irng.randrange(2)) for n in names if irng.randrange(4) == 0}
    if inspect_world(names, supports, weights, evidence) is None:
        evidence = {}
    q, _ = inspect_world(names, supports, weights, evidence)
    ranked = []
    for name in names:
        if name in evidence or weights[name] in (0, 1):
            continue
        qt, _ = inspect_world(names, supports, weights, {**evidence, name: True})
        qf, _ = inspect_world(names, supports, weights, {**evidence, name: False})
        prior = weights[name]
        reduction = q * (1 - q) - (prior * qt * (1 - qt) + (1 - prior) * qf * (1 - qf))
        assert reduction == prior * (1 - prior) * (qt - qf) ** 2
        ranked.append((name, prior, qt, qf, qt - qf, reduction))
    ranked.sort(key=lambda row: (-row[-1], row[0]))
    request = dict(terms=[dict(coefficient=1, factors=sorted(s)) for s in supports],
                   weights={n: float(v) for n, v in weights.items()},
                   include_inspection_priorities=True)
    request['evidence'] = evidence
    inspection_requests.append(request)
    inspection_expected.append((q, ranked))
raw = subprocess.run(['node', str(ROOT / 'scripts/cli.mjs')], input=json.dumps(inspection_requests),
                     text=True, encoding='utf-8', capture_output=True)
assert raw.returncode == 0, raw.stdout
response = json.loads(raw.stdout)
assert response['ok'] and len(response['result']) == len(inspection_expected), response
for index, (result, (q, ranked)) in enumerate(zip(response['result'], inspection_expected)):
    checklist = result['inspection_priorities']
    assert abs(result['conditional_probability'] - float(q)) < 1e-12, index
    assert [item['token'] for item in checklist] == [row[0] for row in ranked], index
    for item, (name, prior, qt, qf, delta, reduction) in zip(checklist, ranked):
        actual = [item['prior'], item['present'], item['absent'], item['delta'],
                  item['expected_variance_reduction']]
        expected = [float(prior), float(qt), float(qf), float(delta), float(reduction)]
        assert all(abs(a - b) < 1e-12 for a, b in zip(actual, expected)), (index, name, actual, expected)
        inspection_comparisons += 1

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
              deletion_exhaustive_comparisons=len(requests),
              closed_form_cases=len(closed_requests), closed_form_assertions=2*len(closed_requests),
              inspection_oracle_cases=len(inspection_requests),
              inspection_priority_comparisons=inspection_comparisons,
              generated_raw_relation_cases=80, status='passed; run moon test for generated cases')
(ROOT / 'docs/oracle-results.json').write_text(json.dumps(report, indent=2)+'\n', encoding='utf-8', newline='\n')
print(json.dumps(report))
