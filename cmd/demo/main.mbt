///|
fn main {
  let orders = @lib.source(
    ["customer", "product"],
    [["Ada", "P1"], ["Ada", "P2"], ["Bo", "P2"]],
    ["o1", "o2", "o3"],
  ).unwrap()
  let stock = @lib.source(
    ["product", "region"],
    [["P1", "north"], ["P2", "north"]],
    ["s1", "s2"],
  ).unwrap()
  let joined = @lib.natural_join(orders, stock).unwrap()
  let result = @lib.project(joined, ["customer"]).unwrap()
  println("Order + inventory explanation: Ada has two independent derivations")
  println(@json.to_json(result).stringify())
  let p = @lib.select_equal(result, "customer", "Ada").unwrap().rows[0].annotation
  println("Minimal sufficient input sets:")
  println(@json.to_json(@lib.witnesses(p).unwrap()).stringify())
  println(
    "Probability with overlapping/shared records is evaluated by possible worlds:",
  )
  println(
    @json.to_json(
      @lib.probability(p, { "o1": 0.9, "o2": 0.8, "s1": 0.7, "s2": 0.6 }).unwrap(),
    ).stringify(),
  )
  println("Which input record should an analyst check first?")
  println(@json.to_json(@lib.relation_impacts(result).unwrap()).stringify())
  println("Shortest sufficient source set for Ada:")
  println(@json.to_json(@lib.smallest_witness(p).unwrap()).stringify())
  println("What if s2 is removed?")

  println(
    @json.to_json(@lib.delete_tokens(result, ["s2"]).unwrap()).stringify(),
  )
  println("Entitlement audit: membership AND grant; either path suffices")
  let members = @lib.source(
    ["user", "group"],
    [["Ada", "ops"], ["Ada", "dev"]],
    ["m1", "m2"],
  ).unwrap()
  let grants = @lib.source(
    ["group", "permission"],
    [["ops", "deploy"], ["dev", "deploy"]],
    ["g1", "g2"],
  ).unwrap()
  let access = @lib.project(@lib.natural_join(members, grants).unwrap(), [
    "user", "permission",
  ]).unwrap()
  println(@json.to_json(access).stringify())
  println("Minimal deletion plans that revoke Ada's deploy access:")
  let plans = @lib.minimal_deletions(access.rows[0].annotation, 2).unwrap()
  println(@json.to_json(plans).stringify())
  println("Apply the first plan to verify that all paths are blocked:")
  println(
    @json.to_json(@lib.delete_tokens(access, plans[0]).unwrap()).stringify(),
  )
  println("Removing one grant retains access through another membership:")
  println(
    @json.to_json(@lib.delete_tokens(access, ["g1"]).unwrap()).stringify(),
  )
  println("ETL reconciliation: two independent ingestion sources")
  let first = @lib.source(["invoice"], [["I-17"]], ["fileA_row1"]).unwrap()
  let second = @lib.source(["invoice"], [["I-17"]], ["fileB_row9"]).unwrap()
  let merged = @lib.union_all(first, second).unwrap()
  println(@json.to_json(merged).stringify())
  println("Sensitivity of output multiplicity to fileA_row1:")
  println(
    @json.to_json(
      @lib.derivative(merged.rows[0].annotation, "fileA_row1").unwrap(),
    ).stringify(),
  )
}
