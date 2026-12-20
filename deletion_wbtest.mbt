///|
test "shared record and alternative deletion plans" {
  let p = polynomial([
    { coefficient: 2, factors: ["a", "a", "b"], },
    { coefficient: 1, factors: ["a", "c"], },
    { coefficient: 9, factors: ["a", "b", "c"], },
    { coefficient: 0, factors: ["ignored"], },
  ]).unwrap()
  assert_true(minimal_deletions(p, 0).unwrap() == [])
  assert_true(minimal_deletions(p, 1).unwrap() == [["a"]])
  let plans = minimal_deletions(p, 3).unwrap()
  assert_true(plans == [["a"], ["b", "c"]])
  for plan in plans {
    assert_true(!survives(p, plan).unwrap())
    for restored in plan {
      assert_true(survives(p, plan.filter(token => token != restored)).unwrap())
    }
  }
}

///|
test "deletion plans for absent, unconditional and malformed results" {
  assert_true(minimal_deletions(constant(0).unwrap(), 0).unwrap() == [[]])
  let present = add(constant(1).unwrap(), token("a").unwrap()).unwrap()
  assert_true(minimal_deletions(present, 16).unwrap() == [])
  assert_true(minimal_deletions(present, -1) is Err(_))
  assert_true(minimal_deletions(present, 17) is Err(_))
  assert_true(
    minimal_deletions({ terms: [{ coefficient: -1, factors: [], }], }, 3)
    is Err(_),
  )
}

///|
test "deletion work and output limits are reported without truncation" {
  let pairs = (count : Int32) => {
    polynomial(
      Array::makei(count, i => { coefficient: 1, factors: ["a\{i}", "b\{i}"], }),
    ).unwrap()
  }
  assert_true(minimal_deletions(pairs(12), 12).unwrap().length() == 4096)
  assert_true(
    minimal_deletions(pairs(13), 13) == Err("deletion result limit 4096"),
  )
  assert_true(
    minimal_deletions(pairs(256), 16) ==
    Err("deletion search work limit 2000000"),
  )
}

///|
test "JSON deletion output is opt in and validates the requested limit" {
  let base = "{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\"]}],\"weights\":{\"a\":0.5}"
  assert_true(!process_json("[" + base + "}]").contains("minimal_deletions"))
  assert_true(
    process_json("[" + base + ",\"max_deletions\":1}]").contains(
      "\"minimal_deletions\":[[\"a\"]]",
    ),
  )
  assert_true(
    process_json("[" + base + ",\"max_deletions\":1.5}]").contains(
      "max_deletions must be an integer",
    ),
  )
  assert_true(
    process_json("[" + base + ",\"max_deletions\":null}]").contains(
      "max_deletions must be an integer",
    ),
  )
}
