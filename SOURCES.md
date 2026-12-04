# Sources and ecosystem comparison

Checked 2026-12-04. Algorithms are established research; this is an independent MoonBit implementation, not a claim of inventing semirings, polynomials or provenance theory. No third-party implementation source or test corpus was copied into the library. Tests and synthetic inputs were authored for this project.

## Algorithm references

- Todd J. Green, Grigoris Karvounarakis, Val Tannen, **Provenance Semirings**, PODS 2007, pp. 31–40, DOI [10.1145/1265530.1265535](https://doi.org/10.1145/1265530.1265535). Publisher metadata was verified via Crossref. ACM full text was blocked; do not interpret this citation as successful full-paper retrieval.
- Val Tannen, [2017 PODS provenance lecture](https://www.cis.upenn.edu/~val/15MayPODS.pdf), linked from the author's university page. Slides 9–13 supply first-party descriptions of K-relations, multiplication on joins/products, addition on union/projection, absence as zero, neutral annotation as one, N[X] and homomorphisms. Read as mathematical reference, no code copied.

Implemented semantics: union adds annotations of equal tuples; projection sums over input tuples mapping to the same output; equality selection retains or discards annotations; natural join multiplies annotations for matching pairs. Nonnegative polynomial coefficients preserve bag derivation multiplicity. Formal derivative is algebraic sensitivity, not a probability derivative. Independent possible-world enumeration interprets token supports as shared Boolean events.

## Adjacent MoonBit projects

| Project | Verified existing ability | Why this project is separate |
|---|---|---|
| [MedSeal](https://github.com/001-Elsa/MedSeal-MBT) | README, evidence API and implementation: Plan/Receipt/SourceRef and digest binding for declared transformations | This library derives tuple explanations by executing relational operators, rather than requiring callers to declare every relationship |
| [MoonLineage](https://github.com/404-32/byc003) | README, API and source: OpenLineage job/dataset upstream/downstream graph | A dataset reachability graph does not retain disjunctive/conjunctive row derivations |
| [MoonFlowGraph](https://github.com/AlexenderSokolov/moonflowgraph) | README, API and source: workflow task DAG, scheduling and execution traces | No tuple algebra in the inspected core |
| [Fathom SQL](https://github.com/tchivs/fathom-sql) | README, lineage model/edges: static table/column SQL lineage | Does not execute values to derive row annotations in inspected sources |
| [luna-poly](https://github.com/Luna-Flow/luna-poly) | README, sparse/context API and code: mature generic multivariate polynomials, arithmetic, evaluation, substitution | Strong adjacent algebra implementation; this project uses a restricted, budgeted N[X] record for provenance and concentrates on relational propagation, witnesses and token removal. General polynomial arithmetic is not new ecosystem value |
| [moon-wfst](https://github.com/okMambaOut/moon-wfst) | Package metadata: weighted transducers and semiring aggregation | Shared mathematical foundation; no claim to originate a semiring abstraction. Source not deeply reviewed |

Upstream reuse was considered. The retained engine has a deliberately small data contract: nonnegative bounded coefficients, repeated record tokens, canonical bag explanations, and shared Boolean support. Generic algebra is not claimed as an independent product. There is no runtime dependency, adapter or upstream endorsement, and none is implied. If an existing relation-provenance implementation is later identified, reassess collaboration/extension rather than relying on different names or algorithms.

## Search limits and evidence

See `docs/NOVELTY.md`: Mooncakes terms provenance/lineage/semiring/how-provenance/relational provenance/polynomial, GitHub repository searches, README/API/core-source comparisons. Broader provenance searches were capped at 20 results, GitHub anonymous search hit a rate limit, and authenticated code search was not available. Several apparently suitable alternatives were rejected because existing projects already covered their core.

Conclusion: **no identical core was found in the finite reviewed sources**. This does not certify universal uniqueness or contest acceptance. Evidence snapshots remain in the local `_scratch/dec2026-novelty` folder; `docs/research-evidence-manifest.json` records their exact paths, sizes and SHA-256 hashes. Project documentation contains citations and comparisons, not redistributed upstream implementation files.
