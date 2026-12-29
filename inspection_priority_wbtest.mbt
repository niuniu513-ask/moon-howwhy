///|
// 检查优先级：方差缩减公式、条件证据、退化先验和输入错误的独立回归。

///|
fn ins_close(got : Double, expected : Double, tolerance : Double) -> Bool {
  (got - expected).abs() <= tolerance
}

///|
fn ins_shared() -> Polynomial {
  polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["a", "c"], },
  ]).unwrap()
}

///|
// 对 a*b+a*c：观察 a 比观察 b/c 更有价值；同时核对每个数值与方差恒等式。
test "inspection priorities rank shared causes by expected variance reduction" {
  let p = ins_shared()
  let weights : Map[String, Double] = { "a": 0.5, "b": 0.4, "c": 0.2 }
  let current = probability(p, weights).unwrap()
  assert_true(ins_close(current, 0.26, 1.0e-15))
  let ranked = inspection_priorities(p, weights, Map([])).unwrap()
  assert_true(ranked.map(x => x.token) == ["a", "b", "c"])
  // a: 先验 1/2，打开后概率 13/25、关闭后 0；delta=13/25。
  assert_true(ins_close(ranked[0].prior, 0.5, 1.0e-15))
  assert_true(ins_close(ranked[0].present, 0.52, 1.0e-15))
  assert_true(ins_close(ranked[0].absent, 0.0, 1.0e-15))
  assert_true(ins_close(ranked[0].delta, 0.52, 1.0e-15))
  assert_true(ins_close(ranked[0].expected_variance_reduction, 0.0676, 1.0e-15))
  // b: delta=2/5，c: delta=3/10；二者共享 a，单看差值会漏掉先验差异。
  assert_true(ins_close(ranked[1].present, 0.5, 1.0e-15))
  assert_true(ins_close(ranked[1].absent, 0.1, 1.0e-15))
  assert_true(ins_close(ranked[1].expected_variance_reduction, 0.0384, 1.0e-15))
  assert_true(ins_close(ranked[2].present, 0.5, 1.0e-15))
  assert_true(ins_close(ranked[2].absent, 0.2, 1.0e-15))
  assert_true(ins_close(ranked[2].expected_variance_reduction, 0.0144, 1.0e-15))
  for item in ranked {
    assert_true(ins_close(item.delta, item.present - item.absent, 1.0e-15))
    let expected = item.prior * (1.0 - item.prior) * item.delta * item.delta
    assert_true(ins_close(item.expected_variance_reduction, expected, 1.0e-15))
    // 观察后的期望剩余方差 = 观察前方差 - 本项报告的方差缩减。
    let residual = item.prior * item.present * (1.0 - item.present) +
      (1.0 - item.prior) * item.absent * (1.0 - item.absent)
    assert_true(
      ins_close(
        residual,
        current * (1.0 - current) - item.expected_variance_reduction,
        1.0e-15,
      ),
    )
  }
}

///|
// 证据已固定的 a 无须重查且无须给权重；其余记录的 delta/方差下降按条件化后概率计算。
test "inspection priorities condition on evidence and drop known records" {
  let p = ins_shared()
  let weights : Map[String, Double] = { "a": 0.5, "b": 0.4, "c": 0.2 }
  let conditioned = inspection_priorities(p, weights, { "a": true }).unwrap()
  assert_true(conditioned.map(x => x.token) == ["b", "c"])
  // a 已为真时结果就是 b 或 c；b 的条件差值 1-0.2=0.8，方差缩减 .4*.6*.64。
  assert_true(ins_close(conditioned[0].present, 1.0, 1.0e-15))
  assert_true(ins_close(conditioned[0].absent, 0.2, 1.0e-15))
  assert_true(ins_close(conditioned[0].delta, 0.8, 1.0e-15))
  assert_true(
    ins_close(conditioned[0].expected_variance_reduction, 0.1536, 1.0e-15),
  )
  assert_true(ins_close(conditioned[1].delta, 0.6, 1.0e-15))
  assert_true(
    ins_close(conditioned[1].expected_variance_reduction, 0.0576, 1.0e-15),
  )
  // 无权重表也能审计已完全固定的公式：a 已知，b 是唯一未固定候选。
  let single = inspection_priorities(p, { "b": 0.3, "c": 0.2 }, {
    "a": true,
    "c": false,
  }).unwrap()
  assert_true(single.length() == 1 && single[0].token == "b")
  // 在 a=true、c=false 下公式已经只剩 b：b 成立则事件成立，否则不成立。
  assert_true(ins_close(single[0].present, 1.0, 1.0e-15))
  assert_true(ins_close(single[0].absent, 0.0, 1.0e-15))
  assert_true(ins_close(single[0].expected_variance_reduction, 0.21, 1.0e-15))
  // 证据使事件取固定值时，仍有非退化先验的记录保留，但检查没有信息增益。
  let known = inspection_priorities(p, weights, { "a": true, "b": true }).unwrap()
  assert_true(known.length() == 1 && known[0].token == "c")
  assert_true(
    known[0].delta == 0.0 && known[0].expected_variance_reduction == 0.0,
  )
}

///|
// 先验为 0 或 1 的记录不产生不确定性；同为零收益时按 token 字典序确定输出。
test "inspection priorities skip degenerate priors and break ties by token" {
  let p = ins_shared()
  let never : Map[String, Double] = { "a": 0.0, "b": 0.4, "c": 0.2 }
  let ranked = inspection_priorities(p, never, Map([])).unwrap()
  assert_true(ranked.map(x => x.token) == ["b", "c"])
  for item in ranked {
    assert_true(item.delta == 0.0)
    assert_true(item.expected_variance_reduction == 0.0)
  }
  let sure : Map[String, Double] = { "a": 1.0, "b": 0.4, "c": 0.2 }
  let rest = inspection_priorities(p, sure, Map([])).unwrap()
  assert_true(rest.map(x => x.token) == ["b", "c"])
  assert_true(ins_close(rest[0].delta, 0.8, 1.0e-15))
  assert_true(ins_close(rest[1].delta, 0.6, 1.0e-15))
  assert_true(ins_close(rest[0].expected_variance_reduction, 0.1536, 1.0e-15))
  assert_true(ins_close(rest[1].expected_variance_reduction, 0.0576, 1.0e-15))
  assert_true(
    inspection_priorities(constant(0).unwrap(), Map([]), Map([])).unwrap() == [],
  )
}

///|
// 非法分布与未知证据不返回部分排名；只对未固定记录要求权重；129 个 token 硬拒绝。
test "inspection priorities validate distributions evidence and limits" {
  let p = ins_shared()
  let weights : Map[String, Double] = { "a": 0.5, "b": 0.4, "c": 0.2 }
  assert_true(
    inspection_priorities(p, weights, { "ghost": true }) ==
    Err("unknown evidence token: ghost"),
  )
  assert_true(
    inspection_priorities(p, { "a": 0.5, "b": 0.4 }, Map([])) ==
    Err("missing token: c"),
  )
  assert_true(
    inspection_priorities(p, { "a": 1.1, "b": 0.4, "c": 0.2 }, Map([])) ==
    Err("probability outside [0,1]"),
  )
  let nan = 0.0 / 0.0
  assert_true(
    inspection_priorities(p, { "a": 0.5, "b": nan, "c": 0.2 }, { "a": true }) ==
    Err("probability outside [0,1]"),
  )
  assert_true(
    inspection_priorities(constant(1).unwrap(), { "unused": -0.1 }, Map([])) ==
    Err("probability outside [0,1]"),
  )
  let invalid : Polynomial = { terms: [{ coefficient: -1, factors: ["a"], }], }
  assert_true(inspection_priorities(invalid, { "a": 0.5 }, Map([])) is Err(_))
  let terms : Array[Term] = Array::makei(128, i => {
    coefficient: 1,
    factors: ["t" + i.to_string()],
  })
  let boundary = polynomial(terms).unwrap()
  let many : Map[String, Double] = Map([])
  for name in tokens(boundary).unwrap() {
    many[name] = 0.5
  }
  assert_true(
    inspection_priorities(boundary, many, Map([])).unwrap().length() == 128,
  )
  let over = polynomial(
    Array::makei(129, i => { coefficient: 1, factors: ["u" + i.to_string()], }),
  ).unwrap()
  assert_true(
    inspection_priorities(over, Map([]), Map([])) ==
    Err("probability attribution token limit 128"),
  )
}
