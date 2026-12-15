///|
/// 边界与错误路径：每个上限、每条校验分支都必须给出确定的 Err，
/// 而不是静默截断或回绕。
fn fill_to(n : Int32) -> String {
  let mut out = "x"
  while out.length() < n {
    out = out + out
  }
  out
}

///|
fn invalid_terms() -> Array[Term] {
  [{ coefficient: -1, factors: ["a"], }]
}

///|
test "JSON rejects oversized payload and malformed syntax" {
  let too_big = process_json(fill_to(1000001))
  assert_true(too_big.contains("\"ok\":false"))
  assert_true(too_big.contains("JSON size limit 1000000"))
  let mut batch = "{}"
  for _ in 0..<1000 {
    batch = batch + ",{}"
  }
  let too_many = process_json("[" + batch + "]")
  assert_true(too_many.contains("batch limit 1000"))
  assert_true(process_json("not json").contains("invalid JSON"))
  assert_true(process_json("[1]").contains("request must be object"))
}

///|
test "JSON rejects every malformed request shape" {
  assert_true(
    process_json("[{\"terms\":1,\"weights\":{}}]").contains(
      "terms array required",
    ),
  )
  assert_true(
    process_json("[{\"terms\":[1],\"weights\":{}}]").contains(
      "term object required",
    ),
  )
  assert_true(
    process_json("[{\"terms\":[{\"factors\":[]}],\"weights\":{}}]").contains(
      "coefficient required",
    ),
  )
  assert_true(
    process_json(
      "[{\"terms\":[{\"coefficient\":-1,\"factors\":[]}],\"weights\":{}}]",
    ).contains("invalid coefficient"),
  )
  assert_true(
    process_json(
      "[{\"terms\":[{\"coefficient\":1.5,\"factors\":[]}],\"weights\":{}}]",
    ).contains("invalid coefficient"),
  )
  assert_true(
    process_json("[{\"terms\":[{\"coefficient\":1}],\"weights\":{}}]").contains(
      "factors required",
    ),
  )
  assert_true(
    process_json(
      "[{\"terms\":[{\"coefficient\":1,\"factors\":[1]}],\"weights\":{}}]",
    ).contains("token must be string"),
  )
  let many = Array::makei(65, i => "\"" + "f" + i.to_string() + "\"")
  let deep = process_json(
    "[{\"terms\":[{\"coefficient\":1,\"factors\":[" +
    many.join(",") +
    "]}],\"weights\":{}}]",
  )
  assert_true(deep.contains("degree limit 64"))
  assert_true(process_json("[{\"terms\":[]}]").contains("weights required"))
  assert_true(
    process_json("[{\"terms\":[],\"weights\":{\"a\":\"x\"}}]").contains(
      "weight must be numeric",
    ),
  )
  assert_true(
    process_json(
      "[{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\"]}],\"weights\":{}}]",
    ).contains("missing token: a"),
  )
  assert_true(
    process_json(
      "[{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\"]}],\"weights\":{\"a\":2.0}}]",
    ).contains("probability outside [0,1]"),
  )
}

///|
test "polynomial construction enforces every documented limit" {
  let wide = Array::makei(65537, i => {
    coefficient: 1,
    factors: ["t" + i.to_string()],
  })
  assert_true(polynomial(wide) is Err("term work limit"))
  let distinct = Array::makei(4097, i => {
    coefficient: 1,
    factors: ["u" + i.to_string()],
  })
  assert_true(polynomial(distinct) is Err("term limit 4096"))
  assert_true(
    polynomial([{ coefficient: -1, factors: ["a"], }])
    is Err("coefficient outside 0..1000000000"),
  )
  assert_true(
    polynomial([{ coefficient: 1000000001, factors: ["a"], }])
    is Err("coefficient outside 0..1000000000"),
  )
  let factors = Array::makei(65, i => "f" + i.to_string())
  assert_true(
    polynomial([{ coefficient: 1, factors, }]) is Err("degree limit 64"),
  )
  assert_true(
    polynomial([{ coefficient: 1, factors: ["a", ""], }]) is Err("empty token"),
  )
  assert_true(
    polynomial([
      { coefficient: 1000000000, factors: ["a"], },
      { coefficient: 1, factors: ["a"], },
    ])
    is Err("coefficient overflow"),
  )
  assert_true(polynomial([]).unwrap().terms.is_empty())
}

///|
test "derived operations validate raw records and their own limits" {
  let bad = Polynomial::{ terms: invalid_terms(), }
  let good = token("a").unwrap()
  assert_true(multiply(bad, good) is Err(_))
  assert_true(multiply(good, bad) is Err(_))
  assert_true(evaluate(bad, Map([])) is Err(_))
  assert_true(derivative(bad, "a") is Err(_))
  assert_true(survives(bad, ["a"]) is Err(_))
  assert_true(witnesses(bad) is Err(_))
  assert_true(probability(bad, Map([])) is Err(_))
  assert_true(tokens(bad) is Err(_))
  assert_true(impacts(bad) is Err(_))
  // 乘积项数上限：257 × 257 > 65536。
  let left = polynomial(
    Array::makei(257, i => { coefficient: 1, factors: ["l" + i.to_string()], }),
  ).unwrap()
  let right = polynomial(
    Array::makei(257, i => { coefficient: 1, factors: ["r" + i.to_string()], }),
  ).unwrap()
  assert_true(multiply(left, right) is Err("product work limit 65536"))
  // 派生系数上限：同一 token 出现两次，系数翻倍越界。
  let twice = polynomial([{ coefficient: 1000000000, factors: ["a", "a"], }]).unwrap()
  assert_true(derivative(twice, "a") is Err("derivative coefficient overflow"))
  // 求值溢出：三个 1e100 权重相乘超过 1e300。
  let big = polynomial([{ coefficient: 1000000000, factors: ["a", "b", "c"], }]).unwrap()
  let heavy : Map[String, Double] = Map([])
  heavy["a"] = 1.0e100
  heavy["b"] = 1.0e100
  heavy["c"] = 1.0e100
  assert_true(evaluate(big, heavy) is Err("evaluation overflow"))
  heavy["a"] = 1.0e101
  assert_true(evaluate(big, heavy) is Err("invalid nonnegative weight"))
  heavy["a"] = -1.0
  assert_true(evaluate(big, heavy) is Err("invalid nonnegative weight"))
  // 超过旧枚举上限的 17 个独立 token：编译式计数给出精确解。
  let many = polynomial(
    Array::makei(17, i => { coefficient: 1, factors: ["p" + i.to_string()], }),
  ).unwrap()
  let weights : Map[String, Double] = Map([])
  for i in 0..<17 {
    weights["p" + i.to_string()] = 0.5
  }
  let many_prob = probability(many, weights).unwrap()
  assert_true((many_prob - (1.0 - 1.0 / 131072.0)).abs() < 1.0e-12)
}

///|
test "relation construction and relational operators reject bad input" {
  let too_many_columns = Array::makei(65, i => "c" + i.to_string())
  assert_true(
    relation(too_many_columns, [])
    is Err("relation limit: 64 columns / 4096 rows"),
  )
  let many_rows = Array::makei(4097, i => {
    cells: ["v" + i.to_string()],
    annotation: token("t" + i.to_string()).unwrap(),
  })
  assert_true(
    source(
      ["c"],
      Array::makei(4097, i => ["v" + i.to_string()]),
      Array::makei(4097, i => "t" + i.to_string()),
    )
    is Err("source limit: 64 columns / 4096 rows"),
  )
  assert_true(
    relation(["c"], many_rows) is Err("relation limit: 64 columns / 4096 rows"),
  )
  assert_true(relation([""], []) is Err("empty or duplicate column"))
  assert_true(relation(["a", "a"], []) is Err("empty or duplicate column"))
  assert_true(
    relation(["a"], [{ cells: ["x", "y"], annotation: token("t").unwrap(), }])
    is Err("row width mismatch"),
  )
  assert_true(
    relation(["a"], [
      { cells: ["x"], annotation: Polynomial::{ terms: invalid_terms(), }, },
    ])
    is Err(_),
  )
  assert_true(
    relation(["x"], [
      {
        cells: ["x"],
        annotation: polynomial([{ coefficient: 1000000000, factors: ["t"], }]).unwrap(),
      },
      {
        cells: ["x"],
        annotation: polynomial([{ coefficient: 1000000000, factors: ["t"], }]).unwrap(),
      },
    ])
    is Err("coefficient overflow"),
  )
  assert_true(
    source(["a"], [["x"], ["y"]], ["t"]) is Err("token count mismatch"),
  )
  assert_true(
    source(["a"], [["x"], ["y"]], ["t", "t"]) is Err("duplicate source token"),
  )
  assert_true(source(["a"], [["x"]], [""]) is Err("empty token"))
}

///|
test "relational operators validate raw relations and enforce work limits" {
  let bad = Relation::{
    columns: ["a"],
    rows: [{ cells: ["x", "y"], annotation: token("t").unwrap(), }],
  }
  assert_true(select_equal(bad, "a", "x") is Err(_))
  assert_true(project(bad, ["a"]) is Err(_))
  assert_true(natural_join(bad, good_relation()) is Err(_))
  assert_true(natural_join(good_relation(), bad) is Err(_))
  assert_true(rename(bad, ["a"]) is Err(_))
  assert_true(delete_tokens(bad, []) is Err(_))
  assert_true(relation_impacts(bad) is Err(_))
  assert_true(
    select_equal(good_relation(), "missing", "x")
    is Err("unknown column: missing"),
  )
  assert_true(
    project(good_relation(), ["missing"]) is Err("unknown column: missing"),
  )
  assert_true(
    rename(good_relation(), ["a", "b"]) is Err("rename width mismatch"),
  )
  // 连接工作量：300 × 300 > 65536。
  let left = source(
    ["k"],
    Array::makei(300, i => ["k" + i.to_string()]),
    Array::makei(300, i => "l" + i.to_string()),
  ).unwrap()
  let right = source(
    ["k"],
    Array::makei(300, i => ["k" + i.to_string()]),
    Array::makei(300, i => "r" + i.to_string()),
  ).unwrap()
  assert_true(natural_join(left, right) is Err("join work limit 65536"))
  // 连接输出上限：65 × 65 = 4225 行超过 4096。
  let wide_left = source(
    ["k", "left"],
    Array::makei(65, i => ["k", "L" + i.to_string()]),
    Array::makei(65, i => "a" + i.to_string()),
  ).unwrap()
  let wide_right = source(
    ["k", "right"],
    Array::makei(65, i => ["k", "R" + i.to_string()]),
    Array::makei(65, i => "b" + i.to_string()),
  ).unwrap()
  assert_true(
    natural_join(wide_left, wide_right) is Err("join output row limit 4096"),
  )
}

///|
test "relation_impacts rejects broken annotations and overflowing totals" {
  let broken = Relation::{
    columns: ["a"],
    rows: [
      {
        cells: ["x"],
        annotation: Polynomial::{
          terms: [
            {
              coefficient: 1,
              factors: Array::makei(65, i => "f" + i.to_string()),
            },
          ],
        },
      },
    ],
  }
  assert_true(relation_impacts(broken) is Err("degree limit 64"))
  let heavy : Array[Term] = [{ coefficient: 1000000000, factors: ["t"], }]
  let saturated = Relation::{
    columns: ["a"],
    rows: [
      { cells: ["x"], annotation: Polynomial::{ terms: heavy, }, },
      { cells: ["y"], annotation: Polynomial::{ terms: heavy, }, },
    ],
  }
  assert_true(
    relation_impacts(saturated) is Err("relation influence overflow 1000000000"),
  )
}

///|
test "join multiplication, probability work limit and influence overflow" {
  // 两侧注释各自合法，但连接后的乘积系数越界。
  let heavy_left = source(["k", "left"], [["k", "L"]], ["t"]).unwrap().rows
  let left = Relation::{
    columns: ["k", "left"],
    rows: [
      {
        cells: ["k", "L"],
        annotation: polynomial([{ coefficient: 1000000000, factors: ["t"], }]).unwrap(),
      },
    ],
  }
  let right = Relation::{
    columns: ["k", "right"],
    rows: [
      {
        cells: ["k", "R"],
        annotation: polynomial([{ coefficient: 1000000000, factors: ["t"], }]).unwrap(),
      },
    ],
  }
  ignore(heavy_left)
  assert_true(natural_join(left, right) is Err("coefficient overflow"))
  // 16 个 token × 153 项：旧枚举超出工作量上限，现在由编译式计数求值。
  // 其中含全部 16 个单位子句，事件等价于「至少一个 token 出现」，
  // 故概率为 1 - 0.5^16 = 0.9999847412109375。
  let names = Array::makei(16, i => "w" + i.to_string())
  let terms : Array[Term] = []
  for n in names {
    terms.push({ coefficient: 1, factors: [n], })
  }
  for i = 0; i < 16; i = i + 1 {
    for j = i + 1; j < 16; j = j + 1 {
      terms.push({ coefficient: 1, factors: [names[i], names[j]], })
    }
  }
  for i = 0; i < 16; i = i + 1 {
    terms.push({
      coefficient: 1,
      factors: [names[i], names[(i + 1) % 16], names[(i + 2) % 16]],
    })
    terms.push({
      coefficient: 1,
      factors: [names[i], names[(i + 3) % 16], names[(i + 7) % 16]],
    })
  }
  let wide = polynomial(terms).unwrap()
  let weights : Map[String, Double] = Map([])
  for n in names {
    weights[n] = 0.5
  }
  let wide_prob = probability(wide, weights).unwrap()
  assert_true((wide_prob - 0.9999847412109375).abs() < 1.0e-12)
  assert_true(
    probability(token("solo").unwrap(), Map([])) is Err("missing token: solo"),
  )
  // 两条不同因子的推导各自合法，合起来的影响计数超过 1e9。
  let split = polynomial([
    { coefficient: 600000000, factors: ["a", "b"], },
    { coefficient: 600000000, factors: ["a", "c"], },
  ]).unwrap()
  assert_true(influence(split, "a") is Err("influence overflow 1000000000"))
}

///|
fn good_relation() -> Relation {
  source(["a"], [["x"]], ["t"]).unwrap()
}
