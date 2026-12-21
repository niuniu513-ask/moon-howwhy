///|
// JSON 适配层的新扩展端到端测试：经过真实 JSON 解码、库计算与序列化。

///|
// 基础请求刻意不含任何扩展字段，用作逐项启用功能的对照。
let jx_base : String = "{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\",\"b\"]},{\"coefficient\":1,\"factors\":[\"a\",\"c\"]}],\"weights\":{\"a\":0.5,\"b\":0.4,\"c\":0.2}"

///|
// 第三个推导 b*c 使删除 a 后仍需在受保护的 b 与普通 c 之间取舍。
let jx_guarded : String = "{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\",\"b\"]},{\"coefficient\":1,\"factors\":[\"a\",\"c\"]},{\"coefficient\":1,\"factors\":[\"b\",\"c\"]}],\"weights\":{\"a\":0.5,\"b\":0.4,\"c\":0.2}"

///|
fn jx_body(extra : String) -> String {
  jx_base + extra + "}"
}

///|
fn jx_request(extra : String) -> String {
  "[" + jx_body(extra) + "]"
}

///|
fn jx_result(text : String) -> Array[Json] {
  let parsed = @json.parse(text, reject_duplicate_keys=true) catch {
    _ => return []
  }
  match parsed {
    Object(root) =>
      match root.get("result") {
        Some(Array(items)) => items
        _ => []
      }
    _ => []
  }
}

///|
fn jx_error(text : String) -> String {
  let parsed = @json.parse(text, reject_duplicate_keys=true) catch {
    _ => return ""
  }
  match parsed {
    Object(root) =>
      match root.get("error") {
        Some(String(message)) => message
        _ => ""
      }
    _ => ""
  }
}

///|
fn jx_field(item : Json, name : String) -> Json {
  match item {
    Object(fields) => fields.get(name).unwrap_or(Json::string(""))
    _ => Json::string("")
  }
}

///|
fn jx_has(item : Json, name : String) -> Bool {
  match item {
    Object(fields) => fields.contains(name)
    _ => false
  }
}

///|
fn jx_at(item : Json, index : Int32) -> Json {
  match item {
    Array(items) =>
      if index >= 0 && index < items.length() {
        items[index]
      } else {
        Json::string("")
      }
    _ => Json::string("")
  }
}

///|
fn jx_count(item : Json) -> Int32 {
  match item {
    Array(items) => items.length()
    _ => -1
  }
}

///|
fn jx_number(item : Json, default : Double) -> Double {
  match item {
    Number(value, ..) => value
    _ => default
  }
}

///|
fn jx_text(item : Json) -> String {
  match item {
    String(text) => text
    _ => "<not a string>"
  }
}

///|
fn jx_close(actual : Double, expected : Double) -> Bool {
  let difference = actual - expected
  difference <= 1.0e-12 && difference >= -1.0e-12
}

///|
test "JSON defaults preserve the seven legacy fields and their values" {
  let response = process_json(jx_request(""))
  let items = jx_result(response)
  assert_eq(items.length(), 1)
  let item = items[0]
  for
    name in [
      "polynomial", "evaluation", "probability", "witnesses", "smallest_witness",
      "tokens", "impacts",
    ] {
    assert_true(jx_has(item, name))
  }
  for
    name in [
      "conditional_probability", "probability_impacts", "deletion_plans", "minimal_deletions",
    ] {
    assert_true(!jx_has(item, name))
  }
  assert_true(jx_close(jx_number(jx_field(item, "evaluation"), -1.0), 0.3))
  assert_true(jx_close(jx_number(jx_field(item, "probability"), -1.0), 0.26))
  assert_eq(jx_count(jx_field(item, "witnesses")), 2)
  assert_eq(jx_count(jx_field(item, "tokens")), 3)
  assert_eq(jx_count(jx_field(item, "impacts")), 3)
  assert_true(response.contains("\"ok\":true"))
}

///|
test "JSON one request enables conditioning, attribution and weighted plans together" {
  let extra = ",\"evidence\":{\"a\":true},\"include_probability_impacts\":true,\"max_plan_cost\":4,\"removal_costs\":{\"a\":3,\"b\":2,\"c\":2}"
  let response = process_json(jx_request(extra))
  let item = jx_result(response)[0]
  // 扩展字段不改变原有无条件概率与符号检查结果。
  assert_true(jx_close(jx_number(jx_field(item, "probability"), -1.0), 0.26))
  assert_eq(jx_count(jx_field(item, "witnesses")), 2)
  assert_true(
    jx_close(jx_number(jx_field(item, "conditional_probability"), -1.0), 0.52),
  )
  let attribution = jx_field(item, "probability_impacts")
  assert_eq(jx_count(attribution), 3)
  let expected_names = ["a", "b", "c"]
  let expected_present = [0.52, 0.5, 0.5]
  let expected_absent = [0.0, 0.1, 0.2]
  let expected_delta = [0.52, 0.4, 0.3]
  for i in 0..<3 {
    let row = jx_at(attribution, i)
    assert_eq(jx_text(jx_field(row, "token")), expected_names[i])
    assert_true(
      jx_close(jx_number(jx_field(row, "present"), -1.0), expected_present[i]),
    )
    assert_true(
      jx_close(jx_number(jx_field(row, "absent"), -1.0), expected_absent[i]),
    )
    assert_true(
      jx_close(jx_number(jx_field(row, "delta"), -1.0), expected_delta[i]),
    )
  }
  let plans = jx_field(item, "deletion_plans")
  assert_eq(jx_count(plans), 2)
  assert_eq(jx_number(jx_field(jx_at(plans, 0), "cost"), -1.0), 3.0)
  assert_eq(jx_text(jx_at(jx_field(jx_at(plans, 0), "removed"), 0)), "a")
  assert_eq(jx_number(jx_field(jx_at(plans, 1), "cost"), -1.0), 4.0)
  assert_eq(jx_text(jx_at(jx_field(jx_at(plans, 1), "removed"), 0)), "b")
  assert_eq(jx_text(jx_at(jx_field(jx_at(plans, 1), "removed"), 1)), "c")
}

///|
test "JSON conditioning handles observed false records and unconditional satisfactions" {
  let extras = [
    ",\"evidence\":{}", ",\"evidence\":{\"a\":true}", ",\"evidence\":{\"c\":true}",
    ",\"evidence\":{\"a\":false,\"b\":true}", ",\"evidence\":{\"a\":true,\"b\":true}",
  ]
  let expected = [0.26, 0.52, 0.5, 0.0, 1.0]
  let batch : Array[String] = []
  for extra in extras {
    batch.push(jx_body(extra))
  }
  let results = jx_result(process_json("[" + batch.join(",") + "]"))
  assert_eq(results.length(), 5)
  for i in 0..<5 {
    assert_true(
      jx_close(
        jx_number(jx_field(results[i], "conditional_probability"), -1.0),
        expected[i],
      ),
    )
  }
}

///|
test "JSON evidence must name a real token and use boolean values" {
  assert_eq(
    process_json(jx_request(",\"evidence\":{\"z\":true}")),
    "{\"ok\":false,\"error\":\"unknown evidence token: z\"}",
  )
  for raw in ["[]", "null", "true", "\"a\""] {
    assert_eq(
      jx_error(process_json(jx_request(",\"evidence\":" + raw))),
      "evidence must be object",
    )
  }
  for raw in ["1", "0", "\"true\"", "null", "[]", "{}"] {
    assert_eq(
      jx_error(process_json(jx_request(",\"evidence\":{\"a\":" + raw + "}"))),
      "evidence value for a must be boolean",
    )
  }
  // 批处理原子失败：前一项可计算，后一项证据非法时绝不返回部分 result。
  let good = jx_body(",\"evidence\":{\"a\":true}")
  let bad = jx_body(",\"evidence\":{\"a\":1}")
  let response = process_json("[" + good + "," + bad + "]")
  assert_true(response.contains("\"ok\":false"))
  assert_true(!response.contains("\"result\""))
  assert_true(response.contains("evidence value for a must be boolean"))
}

///|
test "JSON probability attribution is opt in and rejects non-boolean switches" {
  let disabled = jx_result(
      process_json(jx_request(",\"include_probability_impacts\":false")),
    )[0]
  assert_true(!jx_has(disabled, "probability_impacts"))
  assert_true(!jx_has(disabled, "conditional_probability"))
  for raw in ["1", "\"true\"", "null", "[]", "{}"] {
    assert_eq(
      jx_error(
        process_json(jx_request(",\"include_probability_impacts\":" + raw)),
      ),
      "include_probability_impacts must be boolean",
    )
  }
}

///|
test "JSON planner defaults, tie-breaking, limits and zero budget match the library" {
  let defaults = jx_result(process_json(jx_request(",\"max_plan_cost\":2")))[0]
  let plans = jx_field(defaults, "deletion_plans")
  assert_eq(jx_count(plans), 2)
  assert_eq(jx_number(jx_field(jx_at(plans, 0), "cost"), -1.0), 1.0)
  assert_eq(jx_text(jx_at(jx_field(jx_at(plans, 0), "removed"), 0)), "a")
  assert_eq(jx_number(jx_field(jx_at(plans, 1), "cost"), -1.0), 2.0)
  assert_eq(jx_count(jx_field(jx_at(plans, 1), "removed")), 2)
  // 显式成本让 b,c 组合更便宜；返回顺序随成本而非字典序。
  let weighted = jx_result(
      process_json(
        jx_request(",\"max_plan_cost\":4,\"removal_costs\":{\"a\":3}"),
      ),
    )[0]
  let ranked = jx_field(weighted, "deletion_plans")
  assert_eq(jx_count(ranked), 2)
  assert_eq(jx_number(jx_field(jx_at(ranked, 0), "cost"), -1.0), 2.0)
  assert_eq(jx_text(jx_at(jx_field(jx_at(ranked, 0), "removed"), 0)), "b")
  assert_eq(jx_number(jx_field(jx_at(ranked, 1), "cost"), -1.0), 3.0)
  let limited = jx_result(
      process_json(jx_request(",\"max_plan_cost\":4,\"plan_limit\":1")),
    )[0]
  assert_eq(jx_count(jx_field(limited, "deletion_plans")), 1)
  let zero_budget = jx_result(process_json(jx_request(",\"max_plan_cost\":0")))[0]
  assert_true(jx_has(zero_budget, "deletion_plans"))
  assert_eq(jx_count(jx_field(zero_budget, "deletion_plans")), 0)
}

///|
test "JSON planner forwards protected and required constraints and large costs" {
  let constrained = ",\"max_plan_cost\":3,\"removal_costs\":{\"a\":2},\"protected_tokens\":[\"b\",\"b\"],\"required_tokens\":[\"a\",\"a\"],\"plan_limit\":2}"
  let result = jx_result(process_json("[" + jx_guarded + constrained + "]"))[0]
  let plans = jx_field(result, "deletion_plans")
  assert_eq(jx_count(plans), 1)
  assert_eq(jx_number(jx_field(jx_at(plans, 0), "cost"), -1.0), 3.0)
  assert_eq(jx_count(jx_field(jx_at(plans, 0), "removed")), 2)
  assert_eq(jx_text(jx_at(jx_field(jx_at(plans, 0), "removed"), 0)), "a")
  assert_eq(jx_text(jx_at(jx_field(jx_at(plans, 0), "removed"), 1)), "c")
  // 1e9 是单个成本的闭区间上界；总成本 2e9 超过预算而被正确排除。
  let heavy = jx_request(
    ",\"max_plan_cost\":1000000000,\"removal_costs\":{\"a\":1000000000,\"b\":1000000000,\"c\":1000000000},\"plan_limit\":64",
  )
  let bounded = jx_result(process_json(heavy))[0]
  let heavy_plans = jx_field(bounded, "deletion_plans")
  assert_eq(jx_count(heavy_plans), 1)
  assert_eq(
    jx_number(jx_field(jx_at(heavy_plans, 0), "cost"), -1.0),
    1000000000.0,
  )
  assert_eq(jx_count(jx_field(jx_at(heavy_plans, 0), "removed")), 1)
  // 受保护 b 阻断 a,c? 不：删 a 后仍须删 c，故预算 2 时无可行方案。
  let tight = ",\"max_plan_cost\":2,\"removal_costs\":{\"a\":2},\"protected_tokens\":[\"b\"],\"required_tokens\":[\"a\"]}"
  let none = jx_result(process_json("[" + jx_guarded + tight + "]"))[0]
  assert_true(jx_has(none, "deletion_plans"))
  assert_eq(jx_count(jx_field(none, "deletion_plans")), 0)
}

///|
test "JSON planner shares responses with max_deletions and preserves each result" {
  let extra = ",\"max_deletions\":1,\"max_plan_cost\":2"
  let item = jx_result(process_json(jx_request(extra)))[0]
  let deletions = jx_field(item, "minimal_deletions")
  assert_eq(jx_count(deletions), 1)
  assert_eq(jx_text(jx_at(jx_at(deletions, 0), 0)), "a")
  let plans = jx_field(item, "deletion_plans")
  assert_eq(jx_count(plans), 2)
  assert_eq(jx_number(jx_field(jx_at(plans, 0), "cost"), -1.0), 1.0)
  assert_eq(jx_number(jx_field(jx_at(plans, 1), "cost"), -1.0), 2.0)
}

///|
test "JSON planner fields are rejected unless max_plan_cost activates planning" {
  for
    extra in [
      ",\"removal_costs\":{\"a\":1}", ",\"protected_tokens\":[]", ",\"required_tokens\":[]",
      ",\"plan_limit\":1",
    ] {
    assert_eq(
      jx_error(process_json(jx_request(extra))),
      "max_plan_cost required for deletion plan analysis",
    )
  }
  // 没有指定成本等辅助项时，max_plan_cost 自身即可启用规划。
  assert_eq(
    jx_result(process_json(jx_request(",\"max_plan_cost\":1"))).length(),
    1,
  )
}

///|
test "JSON planner validates max_plan_cost and plan_limit as exact bounded integers" {
  let cost_error = "max_plan_cost must be an integer in 0..1000000000"
  for
    raw in [
      "-1", "1.5", "\"1\"", "null", "true", "[]", "{}", "1000000001", "1000000000.5",
    ] {
    assert_eq(
      jx_error(process_json(jx_request(",\"max_plan_cost\":" + raw))),
      cost_error,
    )
  }
  let limit_error = "plan_limit must be an integer in 1..64"
  for raw in ["0", "-1", "65", "1.5", "\"1\"", "null", "true", "[]", "{}"] {
    assert_eq(
      jx_error(
        process_json(jx_request(",\"max_plan_cost\":2,\"plan_limit\":" + raw)),
      ),
      limit_error,
    )
  }
}

///|
test "JSON planner validates the removal_costs object and every declared integer" {
  for raw in ["[]", "null", "true", "\"a\"", "3"] {
    assert_eq(
      jx_error(
        process_json(
          jx_request(",\"max_plan_cost\":2,\"removal_costs\":" + raw),
        ),
      ),
      "removal_costs must be object",
    )
  }
  let cost_error = "removal cost must be an integer in 1..1000000000"
  for
    raw in ["0", "-1", "1.5", "\"1\"", "null", "true", "[]", "{}", "1000000001"] {
    assert_eq(
      jx_error(
        process_json(
          jx_request(
            ",\"max_plan_cost\":2,\"removal_costs\":{\"a\":" + raw + "}",
          ),
        ),
      ),
      cost_error,
    )
  }
  // 成本表用于未出现在公式中的名字时仍作正整数校验。
  assert_eq(
    jx_error(
      process_json(
        jx_request(",\"max_plan_cost\":2,\"removal_costs\":{\"ghost\":0}"),
      ),
    ),
    cost_error,
  )
}

///|
test "JSON planner validates protected_tokens and required_tokens element types" {
  for label in ["protected_tokens", "required_tokens"] {
    let message = label + " must be an array of strings"
    for
      raw in [
        "\"a\"", "null", "true", "{}", "[1]", "[true]", "[null]", "[\"a\",2]", "[[]]",
      ] {
      let extra = ",\"max_plan_cost\":2,\"" + label + "\":" + raw
      assert_eq(jx_error(process_json(jx_request(extra))), message)
    }
    // 空数组是合法的，表示没有额外保护或必删约束。
    let extra = ",\"max_plan_cost\":2,\"" + label + "\":[]"
    assert_eq(jx_result(process_json(jx_request(extra))).length(), 1)
  }
}

///|
test "JSON planner forwards semantic validation errors instead of inventing plans" {
  let overlap = jx_request(
    ",\"max_plan_cost\":10,\"protected_tokens\":[\"b\"],\"required_tokens\":[\"b\"]",
  )
  assert_eq(jx_error(process_json(overlap)), "required token is protected: b")
  let unknown = jx_request(",\"max_plan_cost\":10,\"required_tokens\":[\"z\"]")
  assert_eq(jx_error(process_json(unknown)), "unknown required token: z")
  let unconditional = "[{\"terms\":[{\"coefficient\":1,\"factors\":[]}],\"weights\":{},\"max_plan_cost\":0}]"
  assert_eq(
    jx_error(process_json(unconditional)),
    "unconditional derivation cannot be blocked",
  )
  // Z 型：零多项式没有需要阻断的推导，空删除方案成本为 0。
  let zero = "[{\"terms\":[],\"weights\":{},\"max_plan_cost\":0}]"
  let plans = jx_field(jx_result(process_json(zero))[0], "deletion_plans")
  assert_eq(jx_count(plans), 1)
  assert_eq(jx_number(jx_field(jx_at(plans, 0), "cost"), -1.0), 0.0)
  assert_eq(jx_count(jx_field(jx_at(plans, 0), "removed")), 0)
}
