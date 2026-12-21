///|
/// 条件概率与概率归因的白盒测试：与独立枚举小世界交叉核对，并覆盖
/// 固定记录后公式合并、权重校验、确定性排序和资源边界。
fn sens_close(got : Double, expected : Double, tolerance : Double) -> Bool {
  (got - expected).abs() <= tolerance
}

///|
/// 按显式证据固定记录状态；枚举仍自由的 token，对每个世界重新规范化并判断。
/// 这是概率引擎之外的独立参考实现，只用于小规模测试。
fn sens_world_probability(
  p : Polynomial,
  probabilities : Map[String, Double],
  evidence : Map[String, Bool],
) -> Double {
  let names = tokens(p).unwrap().filter(name => !evidence.contains(name))
  let mut result = 0.0
  let worlds = 1 << names.length()
  for mask = 0; mask < worlds; mask = mask + 1 {
    let world : Map[String, Double] = Map([])
    for name, observed in evidence {
      world[name] = if observed { 1.0 } else { 0.0 }
    }
    let mut world_probability = 1.0
    for i = 0; i < names.length(); i = i + 1 {
      let name = names[i]
      let probability = probabilities.get(name).unwrap()
      if (mask & (1 << i)) != 0 {
        world[name] = 1.0
        world_probability = world_probability * probability
      } else {
        world[name] = 0.0
        world_probability = world_probability * (1.0 - probability)
      }
    }
    if evaluate(p, world).unwrap() > 0.0 {
      result = result + world_probability
    }
  }
  result
}

///|
/// 共享根因的经典例子：条件化删除已为真的因子、丢弃已为假的项，不除以证据概率。
test "conditional probability fixes evidence and simplifies shared derivations" {
  let p = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["a", "c"], },
  ]).unwrap()
  let weights : Map[String, Double] = { "a": 0.5, "b": 0.4, "c": 0.3 }
  assert_true(sens_close(probability(p, weights).unwrap(), 0.29, 1.0e-15))
  assert_true(
    sens_close(
      conditional_probability(p, weights, Map([])).unwrap(),
      0.29,
      1.0e-15,
    ),
  )
  let a_true = conditional_probability(p, weights, { "a": true }).unwrap()
  assert_true(sens_close(a_true, 0.58, 1.0e-15))
  let a_false = conditional_probability(p, weights, { "a": false }).unwrap()
  assert_true(sens_close(a_false, 0.0, 1.0e-15))
  let b_true = conditional_probability(p, weights, { "b": true }).unwrap()
  assert_true(sens_close(b_true, 0.5, 1.0e-15))
  let b_false = conditional_probability(p, weights, { "b": false }).unwrap()
  assert_true(sens_close(b_false, 0.15, 1.0e-15))
  let c_true = conditional_probability(p, weights, { "c": true }).unwrap()
  assert_true(sens_close(c_true, 0.5, 1.0e-15))
  let c_false = conditional_probability(p, weights, { "c": false }).unwrap()
  assert_true(sens_close(c_false, 0.2, 1.0e-15))
  let both = conditional_probability(p, weights, { "b": true, "c": true }).unwrap()
  assert_true(sens_close(both, 0.5, 1.0e-15))
  let none = conditional_probability(p, weights, { "a": false, "b": true }).unwrap()
  assert_true(sens_close(none, 0.0, 1.0e-15))
}

///|
/// 固定值不再需要先验权重；所有剩余因子都固定时连空权重表也足够。
test "fixed records need no weights and absorbing constants stay exact" {
  let p = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["a", "c"], },
  ]).unwrap()
  let partial : Map[String, Double] = { "b": 0.4, "c": 0.3 }
  let fixed_true = conditional_probability(p, partial, { "a": true }).unwrap()
  assert_true(sens_close(fixed_true, 0.58, 1.0e-15))
  assert_true(
    sens_close(
      conditional_probability(p, Map([]), { "a": false }).unwrap(),
      0.0,
      1.0e-15,
    ),
  )
  assert_true(
    sens_close(
      conditional_probability(p, Map([]), { "a": true, "b": false, "c": false }).unwrap(),
      0.0,
      1.0e-15,
    ),
  )
  // 一条推导被固定为真后，即使其它项失效，结果事件仍恒真。
  let always = add(p, token("d").unwrap()).unwrap()
  assert_true(
    sens_close(
      conditional_probability(always, partial, { "a": true, "d": true }).unwrap(),
      1.0,
      1.0e-15,
    ),
  )
  // 常数项不会被 false 证据删除：c 为假时事件仍因常数项恒真。
  let anchored = add(token("c").unwrap(), constant(1).unwrap()).unwrap()
  assert_true(
    sens_close(
      conditional_probability(anchored, Map([]), { "c": false }).unwrap(),
      1.0,
      1.0e-15,
    ),
  )
  assert_true(
    sens_close(
      conditional_probability(token("c").unwrap(), Map([]), { "c": false }).unwrap(),
      0.0,
      1.0e-15,
    ),
  )
}

///|
/// 条件化后不同项可能合并为同一公式；重新规范化既保留幂等因子，又检查系数溢出。
test "restriction renormalizes merged terms and reports coefficient overflow" {
  let p = polynomial([
    { coefficient: 1, factors: ["a", "x", "x"], },
    { coefficient: 1, factors: ["b", "x"], },
  ]).unwrap()
  let both = conditional_probability(p, { "x": 0.3 }, { "a": true, "b": true }).unwrap()
  assert_true(sens_close(both, 0.3, 1.0e-15))
  let one = conditional_probability(p, { "x": 0.3 }, { "a": true, "b": false }).unwrap()
  assert_true(sens_close(one, 0.3, 1.0e-15))
  let squared = conditional_probability(p, { "x": 0.3 }, {
    "a": true,
    "b": true,
  }).unwrap()
  assert_true(sens_close(squared, 0.3, 1.0e-15))
  let big = polynomial([
    { coefficient: 1000000000, factors: ["a", "x"], },
    { coefficient: 1000000000, factors: ["b", "x"], },
  ]).unwrap()
  assert_true(big.terms.length() == 2)
  assert_true(
    conditional_probability(big, { "x": 0.5 }, { "a": true, "b": true })
    is Err(_),
  )
  assert_true(
    conditional_probability(big, { "x": 0.5 }, { "a": true, "b": false }).unwrap() ==
    0.5,
  )
}

///|
/// 空证据等价基线；拼错证据名、非法剩余权重、矛盾输入都返回 Err。
test "conditional probability validates evidence and residual distribution" {
  let p = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["b", "c"], },
  ]).unwrap()
  let weights : Map[String, Double] = { "a": 0.2, "b": 0.7, "c": 0.4 }
  let baseline = probability(p, weights).unwrap()
  assert_true(conditional_probability(p, weights, Map([])).unwrap() == baseline)
  assert_true(
    conditional_probability(p, weights, { "typo": true }) ==
    Err("unknown evidence token: typo"),
  )
  assert_true(
    conditional_probability(constant(0).unwrap(), Map([]), { "ghost": false }) ==
    Err("unknown evidence token: ghost"),
  )
  let bad : Map[String, Double] = { "b": 0.7, "c": 1.2 }
  assert_true(conditional_probability(p, bad, { "a": true }) is Err(_))
  let missing : Map[String, Double] = { "b": 0.7 }
  assert_true(conditional_probability(p, missing, { "a": true }) is Err(_))
  let negative : Polynomial = { terms: [{ coefficient: -2, factors: ["a"], }], }
  assert_true(conditional_probability(negative, Map([]), Map([])) is Err(_))
}

///|
/// 与逐世界枚举比较：单记录、共享根因、合取链，对每个一致证据子集核对。
test "conditional probability agrees with exhaustive worlds for every evidence state" {
  let p = polynomial([
    { coefficient: 2, factors: ["a", "b"], },
    { coefficient: 1, factors: ["b", "c"], },
    { coefficient: 1, factors: ["d"], },
  ]).unwrap()
  let weights : Map[String, Double] = {
    "a": 0.25,
    "b": 0.6,
    "c": 0.45,
    "d": 0.35,
  }
  let names = tokens(p).unwrap()
  let assignments = 1 << names.length()
  for mask = 0; mask < assignments; mask = mask + 1 {
    let evidence : Map[String, Bool] = Map([])
    for i = 0; i < names.length(); i = i + 1 {
      evidence[names[i]] = (mask & (1 << i)) != 0
    }
    let expected = sens_world_probability(p, weights, evidence)
    let got = conditional_probability(p, weights, evidence).unwrap()
    assert_true(sens_close(got, expected, 1.0e-12))
  }
}

///|
/// 共享根因归因：直接报告的边际差与固定真/假两次条件概率一致，而非推导计数。
test "probability impacts separate shared roots from alternative paths" {
  let p = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["a", "c"], },
  ]).unwrap()
  let weights : Map[String, Double] = { "a": 0.5, "b": 0.4, "c": 0.3 }
  let ranked = probability_impacts(p, weights).unwrap()
  assert_true(ranked.length() == 3)
  assert_true(
    ranked[0].token == "a" && ranked[1].token == "b" && ranked[2].token == "c",
  )
  assert_true(sens_close(ranked[0].present, 0.58, 1.0e-15))
  assert_true(sens_close(ranked[0].absent, 0.0, 1.0e-15))
  assert_true(sens_close(ranked[0].delta, 0.58, 1.0e-15))
  assert_true(sens_close(ranked[1].present, 0.5, 1.0e-15))
  assert_true(sens_close(ranked[1].absent, 0.15, 1.0e-15))
  assert_true(sens_close(ranked[1].delta, 0.35, 1.0e-15))
  assert_true(sens_close(ranked[2].present, 0.5, 1.0e-15))
  assert_true(sens_close(ranked[2].absent, 0.2, 1.0e-15))
  assert_true(sens_close(ranked[2].delta, 0.3, 1.0e-15))
  for item in ranked {
    assert_true(item.delta == item.present - item.absent)
  }
}

///|
/// 对称公式产生完全相同 delta 时按 token 字典序稳定排序；先验为 0 或 1 仍给出固定值摆动。
test "probability attribution sorts ties deterministically and handles extremes" {
  let symmetric = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["c", "d"], },
  ]).unwrap()
  let weights : Map[String, Double] = Map([
    ("a", 0.5),
    ("b", 0.5),
    ("c", 0.5),
    ("d", 0.5),
  ])
  let ranked = probability_impacts(symmetric, weights).unwrap()
  assert_true(ranked.length() == 4)
  let expected_names = ["a", "b", "c", "d"]
  for i = 0; i < ranked.length(); i = i + 1 {
    let item = ranked[i]
    assert_true(item.token == expected_names[i])
    assert_true(sens_close(item.present, 0.625, 1.0e-15))
    assert_true(sens_close(item.absent, 0.25, 1.0e-15))
    assert_true(sens_close(item.delta, 0.375, 1.0e-15))
  }
  let zero_prior = probability_impacts(token("a").unwrap(), { "a": 0.0 }).unwrap()
  assert_true(
    zero_prior == [{ token: "a", present: 1.0, absent: 0.0, delta: 1.0, }],
  )
  let saturated = probability_impacts(token("a").unwrap(), { "a": 1.0 }).unwrap()
  assert_true(
    saturated == [{ token: "a", present: 1.0, absent: 0.0, delta: 1.0, }],
  )
  let redundant = probability_impacts(
    polynomial([{ coefficient: 1, factors: ["a", "a"], }]).unwrap(),
    { "a": 0.25 },
  ).unwrap()
  assert_true(
    redundant == [{ token: "a", present: 1.0, absent: 0.0, delta: 1.0, }],
  )
}

///|
/// 空公式返回空归因；但完整分布校验不被空循环绕过，缺失/非法权重均解释为 Err。
test "probability attribution validates all supplied weights even without tokens" {
  assert_true(probability_impacts(constant(0).unwrap(), Map([])).unwrap() == [])
  assert_true(
    probability_impacts(constant(1).unwrap(), { "unused": 0.5 }).unwrap() == [],
  )
  assert_true(
    probability_impacts(constant(0).unwrap(), { "unused": 1.5 }) ==
    Err("probability outside [0,1]"),
  )
  assert_true(
    probability_impacts(constant(1).unwrap(), { "unused": -0.1 }) ==
    Err("probability outside [0,1]"),
  )
  let nan = 0.0 / 0.0
  assert_true(
    probability_impacts(token("a").unwrap(), { "a": nan }) ==
    Err("probability outside [0,1]"),
  )
  assert_true(
    probability_impacts(token("a").unwrap(), Map([])) == Err("missing token: a"),
  )
  let malformed : Polynomial = {
    terms: [{ coefficient: -1, factors: ["a"], }],
  }
  assert_true(probability_impacts(malformed, Map([])) is Err(_))
}

///|
/// 归因的 128 个不同 token 上限是硬错误，避免逐变量模型计数的平方级放大。
test "probability attribution enforces its token limit before counting" {
  let terms : Array[Term] = Array::makei(129, i => {
    coefficient: 1,
    factors: ["t" + i.to_string()],
  })
  let p = polynomial(terms).unwrap()
  let weights : Map[String, Double] = Map([])
  for name in tokens(p).unwrap() {
    weights[name] = 0.5
  }
  assert_true(
    probability_impacts(p, weights) ==
    Err("probability attribution token limit 128"),
  )
  assert_true(tokens(p).unwrap().length() == 129)
}
