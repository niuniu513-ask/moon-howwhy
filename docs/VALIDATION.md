# Local validation — 2026-12-04

Local source: `D:/moonbit/moon-howwhy`. Toolchain: moon 0.1.20261117, moonc v0.10.21+06da1ed44, moonrun 0.1.20261117. No Git repository initialized.

| Check | Observed result |
|---|---|
| `moon fmt --check` and `moon info` | Passed; generated public interface included |
| `moon check --deny-warn --target all -j 1` | Passed |
| JS check/build/test/demo | Passed; **90 tests, 90 passed** |
| WasmGC build/test/demo | Passed; **90 tests, 90 passed** |
| Wasm build/test/demo | Passed; **90 tests, 90 passed** |
| JSON file adapter `node scripts/cli.mjs examples.json` | Passed; evaluation 0.5, event probability 0.375 |
| Independent Python oracle | **240 polynomial/world cases, 960 comparisons**, all passed |
| Independent raw-row query fixtures | **80 cases**, included in the 90 tests; original row-pair enumeration supplies expected annotations |
| Clean source copy without `_build`/`.mooncakes` | JS check/build, all 90 tests, demo and file adapter passed |

Full ordinary development checks are reproducible with `scripts/verify.ps1`; terminal transcript: `verification.log`. Independent result summary: `oracle-results.json`. The script regenerates oracle fixtures and then runs them; those generated `.mbt` tests are also included in source so a MoonBit-only consumer can run them without Python.

Fresh copy used: `D:/moonbit/_scratch/dec2026-clean-f801c033/moon-howwhy`. The toolchain itself is shared; no project-specific build cache or external packages were copied. This confirms source-level reproducibility in the current toolchain, not arbitrary future compiler compatibility.

The 10 handwritten tests cover semiring identities and coefficient limits, repeated-token derivative, overlapping-world probabilities, join/project/union/remove, self-join bag semantics, zero-column/empty relations, schema errors, defensive copies, JSON errors/duplicate keys, resource budgets and Unicode token canonicalization. They do not prove the implementation correct for every input.

Native executable execution has not been verified. The CI configuration exists but no online CI run was triggered. GitHub publication, Mooncakes package publication, registration, initial review and final contest approval were not performed. These deliberate external omissions do not imply local code failure, but prevent claiming official acceptance. Actual double-project eligibility and December deadlines remain unresolved as recorded in CONTEST.md.
