///|
test "canonical polynomial semiring and overflow" {
  let a = token("a").unwrap()
  let b = token("b").unwrap()
  let zero = constant(0).unwrap()
  let one = constant(1).unwrap()
  assert_true(add(a, zero).unwrap() == a)
  assert_true(multiply(a, one).unwrap() == a)
  assert_true(multiply(a, zero).unwrap() == zero)
  assert_true(add(a, b).unwrap() == add(b, a).unwrap())
  assert_true(
    multiply(a, add(a, b).unwrap()).unwrap() ==
    add(multiply(a, a).unwrap(), multiply(a, b).unwrap()).unwrap(),
  )
  assert_true(polynomial([{ coefficient: -1, factors: [], }]) is Err(_))
  assert_true(token("") is Err(_))
  assert_true(add(constant(1000000000).unwrap(), one) is Err(_))
  assert_true(
    multiply(constant(1000000000).unwrap(), constant(2).unwrap()) is Err(_),
  )
  assert_true(
    polynomial([{ coefficient: 1, factors: Array::make(65, "a"), }]) is Err(_),
  )
}

///|
test "derivative respects multiplicities" {
  let p = polynomial([{ coefficient: 3, factors: ["a", "b", "a"], }]).unwrap()
  assert_true(
    derivative(p, "a").unwrap() ==
    polynomial([{ coefficient: 6, factors: ["a", "b"], }]).unwrap(),
  )
  assert_true(derivative(p, "z").unwrap() == constant(0).unwrap())
  assert_true(evaluate(p, { "a": 2.0, "b": 4.0 }).unwrap() == 48.0)
  assert_true(evaluate(p, { "a": 2.0 }) is Err(_))
  assert_true(evaluate(p, { "a": -1.0, "b": 1.0 }) is Err(_))
}

///|
test "overlapping witnesses probability is not polynomial substitution" {
  let p = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["a", "c"], },
    { coefficient: 2, factors: ["a", "a", "b"], },
  ]).unwrap()
  let ws = witnesses(p).unwrap()
  assert_true(ws == [["a", "b"], ["a", "c"]])
  let prob = probability(p, { "a": 0.5, "b": 0.5, "c": 0.5 }).unwrap()
  assert_true((prob - 0.375).abs() < 1.0e-12)
  assert_true(survives(p, ["a"]).unwrap() == false)
  assert_true(survives(p, ["b"]).unwrap())
  assert_true(probability(constant(5).unwrap(), Map([])).unwrap() == 1.0)
  assert_true(probability(constant(0).unwrap(), Map([])).unwrap() == 0.0)
  assert_true(witnesses(constant(1).unwrap()).unwrap() == [[]])
  assert_true(probability(token("a").unwrap(), { "a": 1.1 }) is Err(_))
}

///|
test "bag duplicates projection join and removal commute" {
  let a = source(["k", "v"], [["1", "A"], ["1", "B"], ["2", "C"]], [
    "a", "b", "c",
  ]).unwrap()
  let b = source(["k", "w"], [["1", "X"], ["2", "Y"]], ["x", "y"]).unwrap()
  let joined = natural_join(a, b).unwrap()
  let p = project(joined, ["k"]).unwrap()
  assert_true(p.rows.length() == 2)
  assert_true(
    p.rows[0].annotation ==
    polynomial([
      { coefficient: 1, factors: ["a", "x"], },
      { coefficient: 1, factors: ["b", "x"], },
    ]).unwrap(),
  )
  let left = delete_tokens(p, ["b", "y"]).unwrap()
  let right = project(
    natural_join(
      delete_tokens(a, ["b", "y"]).unwrap(),
      delete_tokens(b, ["b", "y"]).unwrap(),
    ).unwrap(),
    ["k"],
  ).unwrap()
  assert_true(left == right)
  let doubled = union_all(p, p).unwrap()
  assert_true(
    evaluate(doubled.rows[0].annotation, { "a": 1.0, "b": 1.0, "x": 1.0 }).unwrap() ==
    4.0,
  )
  assert_true(select_equal(a, "v", "B").unwrap().rows.length() == 1)
  assert_true(rename(a, ["key", "value"]).unwrap().columns == ["key", "value"])
}

///|
test "self join squares source tokens and preserves bag semantics" {
  let a = source(["x"], [["v"], ["v"]], ["a", "b"]).unwrap()
  let j = natural_join(a, a).unwrap()
  assert_true(
    j.rows[0].annotation ==
    polynomial([
      { coefficient: 1, factors: ["a", "a"], },
      { coefficient: 2, factors: ["a", "b"], },
      { coefficient: 1, factors: ["b", "b"], },
    ]).unwrap(),
  )
  assert_true(
    (probability(j.rows[0].annotation, { "a": 0.5, "b": 0.5 }).unwrap() - 0.75).abs() <
    1.0e-12,
  )
  assert_true(witnesses(j.rows[0].annotation).unwrap() == [["a"], ["b"]])
}

///|
test "zero column relation empty relation and schema errors" {
  let a = source(["x"], [["v"]], ["a"]).unwrap()
  let unit = relation([], [{ cells: [], annotation: constant(1).unwrap(), }]).unwrap()
  assert_true(natural_join(a, unit).unwrap() == a)
  assert_true(project(a, []).unwrap().rows[0].cells == [])
  assert_true(
    natural_join(a, relation(["y"], []).unwrap()).unwrap().rows.is_empty(),
  )
  assert_true(relation(["x", "x"], []) is Err(_))
  assert_true(source(["x"], [["v"]], ["a", "b"]) is Err(_))
  assert_true(source(["x"], [["v"], ["w"]], ["a", "a"]) is Err(_))
  assert_true(source(["x"], [["v", "w"]], ["a"]) is Err(_))
  assert_true(select_equal(a, "bad", "v") is Err(_))
  assert_true(project(a, ["bad"]) is Err(_))
  assert_true(project(a, ["x", "x"]) is Err(_))
  assert_true(union_all(a, unit) is Err(_))
}

///|
test "canonicalization detaches caller arrays" {
  let factors = ["a"]
  let p = polynomial([{ coefficient: 1, factors, }]).unwrap()
  factors[0] = "changed"
  assert_true(p.terms[0].factors == ["a"])
  let cells = [["v"]]
  let a = source(["x"], cells, ["a"]).unwrap()
  cells[0][0] = "changed"
  assert_true(a.rows[0].cells == ["v"])
}

///|
test "JSON rejects malformed batches and reports results" {
  assert_true(process_json("not json").contains("invalid JSON"))
  assert_true(process_json("{}").contains("expected array"))
  assert_true(
    process_json(
      "[{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\"]}],\"weights\":{\"a\":0.5}}]",
    ).contains("\"probability\":0.5"),
  )
}

///|
test "resource budgets return errors rather than truncated answers" {
  let factors = Array::makei(17, i => "t\{i}")
  let p = polynomial([{ coefficient: 1, factors, }]).unwrap()
  assert_true(probability(p, Map([])) is Err(_))
  assert_true(relation(Array::makei(65, i => "c\{i}"), []) is Err(_))
  let big = polynomial(
    Array::makei(257, i => { coefficient: 1, factors: ["x\{i}"], }),
  ).unwrap()
  assert_true(multiply(big, big) is Err(_))
  assert_true(
    derivative(
      polynomial([{ coefficient: 1000000000, factors: ["a", "a"], }]).unwrap(),
      "a",
    )
    is Err(_),
  )
}

///|
test "Unicode tokens and shared sources have deterministic canonical order" {
  let a = polynomial([{ coefficient: 1, factors: ["来源", "aa", "b"], }]).unwrap()
  let b = polynomial([{ coefficient: 1, factors: ["b", "来源", "aa"], }]).unwrap()
  assert_true(a == b)
  assert_true(a.terms[0].factors == ["aa", "b", "来源"])
  assert_true(
    process_json("[{\"terms\":[],\"terms\":[],\"weights\":{}}]").contains(
      "invalid JSON",
    ),
  )
}
