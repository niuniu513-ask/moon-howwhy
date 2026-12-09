///|
/// 覆盖 tokens / influence / impacts / smallest_witness / relation_impacts：
/// 计数语义、排序确定性、并列取值、空输入与溢出错误路径。
test "tokens and impacts rank shared records by derivation count" {
  let p = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["a", "c"], },
    { coefficient: 2, factors: ["a", "a", "b"], },
  ]).unwrap()
  assert_true(tokens(p).unwrap() == ["a", "b", "c"])
  assert_true(tokens(constant(7).unwrap()).unwrap() == [])
  // a 出现在三条推导中，其中一条用了两次：1 + 1 + 2*2 = 6。
  assert_true(influence(p, "a").unwrap() == 6)
  assert_true(influence(p, "b").unwrap() == 3)
  assert_true(influence(p, "c").unwrap() == 1)
  assert_true(influence(p, "missing").unwrap() == 0)
  let ranked = impacts(p).unwrap()
  assert_true(ranked.length() == 3)
  assert_true(ranked[0].token == "a" && ranked[0].count == 6)
  assert_true(ranked[1].token == "b" && ranked[1].count == 3)
  assert_true(ranked[2].token == "c" && ranked[2].count == 1)
  // 计数升序不可能出现，排序必须是确定的降序。
  assert_true(impacts(p).unwrap() == ranked)
}

///|
/// influence 必须等于 derivative 在全 1 代入下的值，且与逐项计数一致。
test "influence matches derivative at all ones on every token" {
  let p = polynomial([
    { coefficient: 3, factors: ["x", "y"], },
    { coefficient: 2, factors: ["y", "y", "z"], },
    { coefficient: 1, factors: ["z"], },
  ]).unwrap()
  let ones : Map[String, Double] = Map([])
  for name in tokens(p).unwrap() {
    ones[name] = 1.0
  }
  for name in tokens(p).unwrap() {
    let via_derivative = evaluate(derivative(p, name).unwrap(), ones).unwrap()
    let via_influence = influence(p, name).unwrap().to_double()
    assert_true(via_derivative == via_influence)
  }
  // 各 token 影响之和等于每条推导的 系数乘因子数 之和。
  let mut expected = 0
  for term in p.terms {
    expected = expected + term.coefficient * term.factors.length()
  }
  let mut summed = 0
  for impact in impacts(p).unwrap() {
    summed = summed + impact.count
  }
  assert_true(expected == summed)
  // 全 1 代入给出期望重数，恒等于系数之和，与影响之和只在单因子时一致。
  assert_true(evaluate(p, ones).unwrap() == 6.0)
}

///|
/// 影响计数的边界与溢出：系数上限内可算，超出上限返回 Err 而不是回绕。
test "influence reports overflow instead of wrapping" {
  let heavy = polynomial([{ coefficient: 1000000000, factors: ["a", "a"], }]).unwrap()
  assert_true(influence(heavy, "a") is Err(_))
  let okay = polynomial([{ coefficient: 500000000, factors: ["a", "a"], }]).unwrap()
  assert_true(influence(okay, "a").unwrap() == 1000000000)
  assert_true(impacts(constant(0).unwrap()).unwrap() == [])
}

///|
/// smallest_witness 取最短的一组，长度相同时取字典序最小；空多项式报错。
test "smallest_witness picks shortest then lexicographically first" {
  let p = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["c"], },
    { coefficient: 1, factors: ["d"], },
  ]).unwrap()
  assert_true(witnesses(p).unwrap().length() == 3)
  assert_true(smallest_witness(p).unwrap() == ["c"])
  let tie = polynomial([
    { coefficient: 1, factors: ["m"], },
    { coefficient: 1, factors: ["b"], },
  ]).unwrap()
  assert_true(smallest_witness(tie).unwrap() == ["b"])
  let superset = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["a"], },
  ]).unwrap()
  assert_true(witnesses(superset).unwrap() == [["a"]])
  assert_true(smallest_witness(superset).unwrap() == ["a"])
  assert_true(smallest_witness(constant(0).unwrap()) is Err(_))
}

///|
/// relation_impacts 汇总每一行的计数，并在相同计数下按 token 排序。
test "relation_impacts aggregates rows deterministically" {
  let orders = source(["customer", "product"], [["Ada", "P1"], ["Ada", "P2"]], [
    "o1", "o2",
  ]).unwrap()
  let stock = source(["product"], [["P1"], ["P2"], ["P1"]], ["s1", "s2", "s3"]).unwrap()
  let joined = natural_join(orders, stock).unwrap()
  let projected = project(joined, ["customer"]).unwrap()
  assert_true(projected.rows.length() == 1)
  let ranked = relation_impacts(projected).unwrap()
  assert_true(ranked.length() == 5)
  // P1 通过 s1 与 s3 两次命中 o1，P2 通过 s2 命中 o2。
  assert_true(ranked[0].count == 2)
  let tokens_ranked = ranked.map(x => x.token)
  assert_true(tokens_ranked.contains("o1") && tokens_ranked.contains("o2"))
  assert_true(relation_impacts(projected).unwrap() == ranked)
  let empty = source(["x"], [], []).unwrap()
  assert_true(relation_impacts(empty).unwrap() == [])
}

///|
/// JSON 适配层输出新增的 tokens / impacts / smallest_witness，空项不整体失败。
test "JSON exposes ranked impacts and shortest witness" {
  let ok = process_json(
    "[{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\",\"b\"]},{\"coefficient\":1,\"factors\":[\"a\",\"c\"]}],\"weights\":{\"a\":0.5,\"b\":0.5,\"c\":0.5}}]",
  )
  assert_true(ok.contains("\"probability\":0.375"))
  assert_true(
    ok.contains("\"smallest_witness\":[\"a\",\"c\"]") ||
    ok.contains("\"smallest_witness\":[\"a\",\"b\"]"),
  )
  assert_true(ok.contains("\"token\":\"a\",\"count\":2"))
  let empty = process_json("[{\"terms\":[],\"weights\":{}}]")
  assert_true(empty.contains("\"ok\":true"))
  assert_true(empty.contains("\"smallest_witness\":[]"))
  assert_true(empty.contains("\"impacts\":[]"))
}
