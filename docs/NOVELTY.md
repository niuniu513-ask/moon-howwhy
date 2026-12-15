# December 2026 bounded novelty research

Research date: 2026-12-04 (Asia/Shanghai). Scope: publicly indexed Mooncakes package search and GitHub repository search, followed by README/API/source inspection. No universal absence claim; private, unindexed, renamed, newly published projects and undocumented code remain possible. GitHub code search was not used because it requires authentication; repository search indexes names/descriptions/readmes only as supported by GitHub. GitHub search rate limiting appeared in round 3 (403); failed queries are preserved, not treated as zero.

## Candidate retained: semiring relational provenance

Proposed independent core: tuple-annotated positive relational algebra (select/project/union/join), canonical nonnegative-integer polynomial how-provenance, nonnegative-real evaluation and Boolean support interpretation, bounded minimal witnesses and what-if removal. This is a relational execution algebra, not a record-source receipt, dataset graph, or SQL AST lineage extractor.

Mooncakes queries (limit=20 each): provenance, lineage, semiring, how-provenance, provenance semiring, relational provenance, polynomial. Exact compound queries `provenance semiring` and `relational provenance` returned zero. Broad provenance/lineage queries hit the 20-result limit and are NOT exhaustive. See mooncakes-summary.json and mooncakes-round2-summary.json plus raw per-query snapshots. GitHub completed queries MoonBit lineage (2), language:MoonBit semiring (1); other provenance queries suffered EOF/403 and are explicitly unresolved. Parent agent has independent GitHub provenance results.

### Adjacent projects and inspected evidence

| Public project | Actual inspected coverage | Difference from retained candidate |
|---|---|---|
| [MedSeal-MBT](https://github.com/001-Elsa/MedSeal-MBT) | master README, api/evidence/pkg.generated.mbti, api/evidence/evidence.mbt: Plan, Receipt, SourceRef, SHA256, binding verification. Source explicitly: library records provenance; it does not interpret or transform values. | No relation operators, annotation polynomial propagation or semiring evaluation in inspected evidence API. Row provenance is declared by caller, not derived from relation operations. |
| [MoonLineage](https://github.com/404-32/byc003) | main README, pkg.generated.mbti, moonlineage.mbt: OpenLineage 2.0.2 RunEvent/Job/Dataset graph, transitive upstream/downstream and schema diff. | Dataset/job graph connectivity, not tuple-level alternative/conjunctive derivations. |
| [MoonFlowGraph](https://github.com/AlexenderSokolov/moonflowgraph) | main README, pkg.generated.mbti, flowgraph.mbt: TaskId, TaskNode, Dependency, ExecutionPlan, Trace and scheduling/status. | Task workflow DAG rather than relational annotation algebra. |
| [Fathom SQL](https://github.com/tchivs/fathom-sql) | master README, lineage/model.mbt, lineage/edges.mbt: derive_lineage from SQL analysis/catalog; table/column source edges and unsupported gaps. | Static SQL column lineage, not execution of tuple values with how-provenance. |
| [moon-wfst](https://github.com/okMambaOut/moon-wfst) | Mooncakes package metadata: weighted finite-state transducer graph algorithms and semiring aggregation. README/source not deeply inspected here. | Shared mathematical semiring foundation; distinct inputs/outputs/core workflow. Need disclose as adjacent algebra use, not claim semiring itself new. |
| [luna-poly](https://github.com/Luna-Flow/luna-poly) | README 0.4.1, immutable sparse/context generated APIs, sparse_polynomial.mbt, context.mbt, architecture inspected. Canonical multivariate sparse ordered-map polynomials with generic coefficients, named contexts, addition/multiplication, eval, partial eval and substitution. | Strong overlap with generic polynomial arithmetic and evaluation; not tuple-level select/project/union/join or query provenance. Treat those generic facilities as existing. A specialized provenance implementation must establish relational semantics and justify budgeted annotation representation, not claim sparse polynomials themselves new. |

Source snapshots are stored with repo prefix (e.g. MedSeal-api_evidence_evidence.mbt). Tree snapshots preserve exact discovered paths. No third-party code is copied into an implementation. Proposed status: limited reviewed sources show no identical relational provenance core; justified to begin implementation while retaining these limits and pending broader code-index search.

## Rejected directions

- Relational normalization: [LuoYunxin1/moonnormal](https://github.com/LuoYunxin1/moonnormal). README and pkg.generated.mbti inspected: closures, candidate keys, minimal cover, 3NF synthesis, BCNF decomposition, lossless chase, dependency preservation, tuple audits. Same core. Do not build another for novelty.
- Static fault tree: [forey217/moonfault](https://github.com/forey217/moonfault). README and pkg.generated.mbti inspected: ROBDD probabilities, shared events, minimal cut sets, signed primes and importance. Same core. [MoonBDD](https://github.com/oyjh0381/MoonBDD) also covers ROBDD.
- Conformal prediction: [LuoYunxin1/moonconformal](https://github.com/LuoYunxin1/moonconformal). GitHub and Mooncakes metadata explicitly cover regression intervals, classification sets, CV+, Mondrian, joint coverage. Same candidate core; do not develop.
- Differential privacy accountant: Mooncakes `privacy budget` and `Renyi` found [ppyq882/moon-privacy-budget](https://github.com/ppyq882/moon-privacy-budget); parent independently read details. High overlap.
- Dempster Shafer: Mooncakes `Dempster` and `Shafer` found [TWISTY2Ynb/moonbelief](https://github.com/TWISTY2Ynb/moonbelief), finite-frame belief calculus/conflict fusion/explainable decisions. High overlap; metadata evidence only.
- Fountain codes: Mooncakes `fountain code` found [NekoYume517/ltcode](https://github.com/NekoYume517/ltcode) and [cauchyQ/moon-raptorq](https://github.com/cauchyQ/moon-raptorq). Existing LT/RaptorQ scope; reject.

## Optional fair allocation direction

Mooncakes exact phrase queries fair division / envy free / maximin share / cake cutting / dominant resource fairness returned zero, as recorded in mooncakes-round3-summary.json. This is only an initial screen, not enough to claim novelty; GitHub, Chinese synonyms, allocation/fairness broad terms and adjacent auction/matching projects still need inspection. General resource allocation, market matching and optimization undoubtedly exist and should not be hidden.


## Algorithm sources and precise attribution

1. Todd J. Green, Grigoris Karvounarakis, Val Tannen. **Provenance semirings**. PODS 2007, pp. 31–40. DOI [10.1145/1265530.1265535](https://doi.org/10.1145/1265530.1265535). Current Crossref publisher metadata directly verified title, authors, 2007-06-11 publication and pages: [Crossref record](https://api.crossref.org/works/10.1145/1265530.1265535), saved `paper3-2.json`. ACM landing/PDF returned HTTP 403; original 2007 abstract/full text were not retrieved, so do NOT claim paper text read or quote its abstract.
2. A directly obtained author-hosted primary exposition is Val Tannen, **The Semiring Framework for Database Provenance**, PODS 2017 Test-of-Time/Gems talk. Author homepage explicitly links it: [homepage](https://www.cis.upenn.edu/~val/), [slides PDF](https://www.cis.upenn.edu/~val/15MayPODS.pdf). Download saved `paper2-1.pdf`; extracted text `tannen-2017.txt`. Slide 8 explains joint versus alternative use and evaluation for trust/access/confidence/prices; slide 9 assigns multiplication to join/product and addition to union/projection, 0 to absence and 1 to neutral untracked data; slide 10 defines positive K-relational algebra over commutative semirings; slides 12–13 explain N[X], polynomial annotations, homomorphisms and derivation multiplicity; references slide identifies the 2007 paper.

Implementation definitions below are our concise mathematical restatement, not copied program code or a verbatim paper extract. For a finite-support annotated relation R: Tuple -> K:

- Union on compatible schemas: `(R union S)(t) = R(t) + S(t)`.
- Selection: `(select_P R)(t) = R(t)` when P(t), otherwise 0.
- Projection to attributes A: `(project_A R)(u) = sum_{t with t|A=u} R(t)`.
- Natural join: `(R join S)(t) = R(t|schema(R)) * S(t|schema(S))` for compatible t; equality of shared values is required.
- Rename changes attribute labels and retains annotations; zero annotation means absent tuple.
- Provenance domain N[X] uses independent source tokens as indeterminates, nonnegative integer coefficients for alternative derivation multiplicity and exponent multiplicity for repeated/self-join use. Setting a token to zero performs a removal what-if in positive queries; evaluating all tokens to one yields derivation count. Boolean OR/AND gives presence. Tropical min/plus gives minimum derivation cost only when the evaluation map and constants follow that semiring.

No difference, negation, NULL, aggregates, recursive queries or probabilistic independence guarantees follow automatically from these definitions. In particular evaluating a polynomial numerically at probabilities is generally NOT exact event probability when derivations overlap.

## luna-poly detailed core comparison (2026-12-04)

The actual source `src/immut/sparse/sparse_polynomial.mbt` stores `SortedMap[ExponentVector,A]`, canonicalizes terms and provides generic addition/multiplication. `src/immut/context/context.mbt` adds VariableContext, sparse/term storage, named evaluation, partial evaluation and substitution. Public sparse signatures constrain coefficient A with Eq/AddMonoid/Mul/One rather than enforce nonnegative integer arithmetic. Thus natural/integer-coefficient multivariate arithmetic can already be represented with suitable coefficient instances, but a nonnegative bounded checked arithmetic policy is not by itself enough distinct ecosystem value. Neither inspected sparse/context APIs nor the repository source tree expose relational table schema, tuple select/project/union/join, source-row witness, or query what-if APIs.

New-project justification should say: it delivers positive relational provenance semantics and query explanations, not a competing general polynomial library. Generic polynomial operations are mathematical background and already available. Prefer interoperable conversion/adapter evidence where practical; merely citing luna-poly is not an extension relationship. No source code was copied. luna-poly's source license is Apache-2.0; if implementation later directly reuses code/dependency, comply with that license and describe it accurately.

## Delivered implementation scope

The retained project is moon-howwhy. It implements expanded canonical polynomials, not compressed circuits or a generic semiring-trait framework. No cost semiring, SQL parser or database adapter is delivered. Read README.md and SOURCES.md for final APIs and limits; candidate wording elsewhere records research history only.

0.3.0 update (2026-12-15): exact event probability for the algebraic provenance DNF is now computed internally by compiled weighted model counting (subsumption, linear single-clause evaluation, independent-component factorization, Shannon expansion, memoization, and a deterministic work budget). This is an engineering extension of standard WMC ideas, not a novelty claim for model counting or #SAT. No external solver is embedded and no upstream code is copied. The independent Python oracle and closed-form checks remain reference evidence only.
