///|
/// 0.3.0 编译式精确概率引擎的回归：覆盖旧实现的规模墙之外、边界权重、
/// 子句包含、重复因子、独立分量、共享变量链以及确定性工作预算。

///|
fn probability_close(got : Double, expected : Double, tol : Double) -> Bool {
  (got - expected).abs() <= tol
}

///|
test "probability sums thousands of independent unit clauses exactly" {
  for n in [17, 64, 256, 4096] {
    let terms : Array[Term] = []
    let weights : Map[String, Double] = Map([])
    for i = 0; i < n; i = i + 1 {
      let name = "u" + i.to_string()
      terms.push({ coefficient: 1, factors: [name], })
      // p_i = 1/(i+2)，所以 Π(1-p_i) = 1/(n+1)，答案有闭式。
      weights[name] = 1.0 / (i + 2).to_double()
    }
    let p = polynomial(terms).unwrap()
    let got = probability(p, weights).unwrap()
    assert_true(
      probability_close(got, n.to_double() / (n + 1).to_double(), 1.0e-12),
    )
  }
}

///|
test "probability handles deterministic and impossible token weights" {
  let empty_weights : Map[String, Double] = Map([])
  assert_eq(probability(constant(7).unwrap(), empty_weights).unwrap(), 1.0)
  assert_eq(probability(constant(0).unwrap(), empty_weights).unwrap(), 0.0)
  // p=0 杀死含它的项，但其它推导保留。
  let ab_c = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["c"], },
  ]).unwrap()
  let w0 : Map[String, Double] = Map([("a", 0.0), ("b", 0.5), ("c", 0.4)])
  assert_true(probability_close(probability(ab_c, w0).unwrap(), 0.4, 1.0e-15))
  // p=1 从项中消去该 token：a*b 在 a=1 时退化为 b，与 c 合并得 0.55。
  let w1 : Map[String, Double] = Map([("a", 1.0), ("b", 0.25), ("c", 0.4)])
  assert_true(probability_close(probability(ab_c, w1).unwrap(), 0.55, 1.0e-15))
  // a=1,b=0.5,c=0.2：第一项退化为 b，b∨c 的概率为 1-0.5*0.8=0.6。
  let w2 : Map[String, Double] = Map([("a", 1.0), ("b", 0.5), ("c", 0.2)])
  assert_true(probability_close(probability(ab_c, w2).unwrap(), 0.6, 1.0e-15))
  let c_true : Map[String, Double] = Map([("c", 1.0), ("a", 0.0), ("b", 0.5)])
  assert_true(
    probability_close(probability(ab_c, c_true).unwrap(), 1.0, 1.0e-15),
  )
}

///|
test "probability ignores subsumed terms and repeated factors" {
  let weights : Map[String, Double] = Map([("a", 0.3), ("b", 0.6)])
  let subsumed = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 4, factors: ["a"], },
    { coefficient: 2, factors: ["a", "a", "b"], },
  ]).unwrap()
  assert_true(
    probability_close(probability(subsumed, weights).unwrap(), 0.3, 1.0e-15),
  )
  let repeated = polynomial([{ coefficient: 9, factors: ["a", "b", "a", "b"], }]).unwrap()
  assert_true(
    probability_close(probability(repeated, weights).unwrap(), 0.18, 1.0e-15),
  )
  // 项顺序与因子顺序不改变概率。
  let p1 = polynomial([
    { coefficient: 1, factors: ["c", "d"], },
    { coefficient: 1, factors: ["b", "a"], },
  ]).unwrap()
  let p2 = polynomial([
    { coefficient: 3, factors: ["a", "b"], },
    { coefficient: 2, factors: ["d", "c"], },
  ]).unwrap()
  let w4 : Map[String, Double] = Map([
    ("a", 0.25),
    ("b", 0.5),
    ("c", 0.6),
    ("d", 0.8),
  ])
  let q1 = probability(p1, w4).unwrap()
  let q2 = probability(p2, w4).unwrap()
  assert_eq(q1, q2)
  assert_true(
    probability_close(q1, 1.0 - (1.0 - 0.125) * (1.0 - 0.48), 1.0e-15),
  )
}

///|
test "probability factors independent components but keeps shared chains" {
  // 两块不相交的推导：a*b 与 c*d，概率相乘后取补。
  let disjoint = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["c", "d"], },
  ]).unwrap()
  let w4 : Map[String, Double] = Map([
    ("a", 0.25),
    ("b", 0.5),
    ("c", 0.6),
    ("d", 0.8),
  ])
  assert_true(
    probability_close(probability(disjoint, w4).unwrap(), 0.545, 1.0e-15),
  )
  // 共享变量的链 a*b + b*c + c*d（全 0.5）：手工枚举 (b,c) 得 0.4375。
  let chain = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["b", "c"], },
    { coefficient: 1, factors: ["c", "d"], },
  ]).unwrap()
  let half : Map[String, Double] = Map([
    ("a", 0.5),
    ("b", 0.5),
    ("c", 0.5),
    ("d", 0.5),
  ])
  assert_true(
    probability_close(probability(chain, half).unwrap(), 0.5, 1.0e-15),
  )
}

///|
test "probability rejects invalid weights before counting" {
  let p = polynomial([{ coefficient: 1, factors: ["a"], }]).unwrap()
  let z = 0.0
  let nan = z / z
  assert_true(probability(p, Map([])) is Err("missing token: a"))
  assert_true(
    probability(p, Map([("a", -0.1)])) is Err("probability outside [0,1]"),
  )
  assert_true(
    probability(p, Map([("a", 1.1)])) is Err("probability outside [0,1]"),
  )
  assert_true(
    probability(p, Map([("a", nan)])) is Err("probability outside [0,1]"),
  )
}

///|
/// 固定 LCG 生成的 50 变量、250 条随机 3-DNF（去重子句）。
/// 该公式结构不足以在 2,000,000 工作单位内化简完，必须确定性地报 Err。
fn hard_dnf() -> Polynomial {
  let target = 250
  let mut state = 12345UL
  let seen : Map[String, Bool] = Map([])
  let terms : Array[Term] = []
  let mut tries = 0
  while terms.length() < target && tries < target * 50 {
    tries = tries + 1
    let idx : Array[Int32] = []
    while idx.length() < 3 {
      state = (state * 1664525UL + 1013904223UL) % 4294967296UL
      let v = (state % 50UL).to_int()
      if !idx.contains(v) {
        idx.push(v)
      }
    }
    idx.sort_by((a, b) => if a < b { -1 } else if a > b { 1 } else { 0 })
    let key = idx.map(v => v.to_string()).join(",")
    if !seen.contains(key) {
      seen[key] = true
      let factors = idx.map(v => "v" + v.to_string())
      terms.push({ coefficient: 1, factors, })
    }
  }
  polynomial(terms).unwrap()
}

///|
test "probability enforces a deterministic work budget" {
  let p = hard_dnf()
  assert_eq(tokens(p).unwrap().length(), 50)
  let weights : Map[String, Double] = Map([])
  let pool = [0.5, 0.25, 0.75, 0.1, 0.9, 1.0 / 3.0]
  for i = 0; i < 50; i = i + 1 {
    weights["v" + i.to_string()] = pool[i % pool.length()]
  }
  assert_true(probability(p, weights) is Err("probability work limit 2000000"))
}

///|
test "independent remote tail events keep their nonzero probability" {
  let p = add(token("a").unwrap(), token("b").unwrap()).unwrap()
  let actual = probability(p, { "a": 1.0e-25, "b": 2.0e-25 }).unwrap()
  assert_true((actual / 3.0e-25 - 1.0).abs() < 1.0e-12)
}
