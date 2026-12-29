///|
// 规范化 JSON 编解码与封闭请求协议的回归：成功路径、错误路径和原子失败。

///|
fn codec_grow(text : String, target : Int32) -> String {
  let mut out = text
  while out.length() < target {
    out = out + out
  }
  out
}

///|
fn codec_poly_error(text : String) -> String {
  match polynomial_from_json(text) {
    Ok(_) => "unexpected success"
    Err(e) => e
  }
}

///|
fn codec_rel_error(text : String) -> String {
  match relation_from_json(text) {
    Ok(_) => "unexpected success"
    Err(e) => e
  }
}

///|
fn codec_json_error(text : String) -> String {
  let parsed = @json.parse(text) catch { _ => return "response is not JSON" }
  match parsed {
    Object(root) =>
      match root.get("error") {
        Some(String(message)) => message
        _ => "response has no string error"
      }
    _ => "response is not an object"
  }
}

///|
fn codec_items(text : String) -> Array[Json] {
  let parsed = @json.parse(text) catch { _ => return [] }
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
fn codec_field(item : Json, name : String) -> Json {
  match item {
    Object(fields) => fields.get(name).unwrap_or(Json::string(""))
    _ => Json::string("")
  }
}

///|
fn codec_text(item : Json, name : String) -> String {
  match codec_field(item, name) {
    String(value) => value
    _ => ""
  }
}

///|
fn codec_number(item : Json, name : String) -> Double {
  match codec_field(item, name) {
    Number(value, ..) => value
    _ => -1.0
  }
}

///|
fn codec_base_open() -> String {
  "{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\",\"b\"]},{\"coefficient\":1,\"factors\":[\"a\",\"c\"]}],\"weights\":{\"a\":0.5,\"b\":0.4,\"c\":0.2}"
}

///|
// 稳定规范表示往返恒等；含 Unicode、转义、重复因子、上限系数、常量与零项消去。
test "polynomial_from_json round-trips canonical polynomials" {
  let weird = "来源\"\\\n\t😀"
  let repeated = polynomial([
    { coefficient: 2, factors: [weird, weird], },
    { coefficient: 1000000000, factors: ["a"], },
  ]).unwrap()
  let variants : Array[Polynomial] = [
    repeated,
    constant(0).unwrap(),
    constant(1).unwrap(),
    token(weird).unwrap(),
    polynomial([
      { coefficient: 0, factors: ["ignored"], },
      { coefficient: 1, factors: ["a", "b"], },
    ]).unwrap(),
  ]
  for p in variants {
    let encoded = @json.to_json(p).stringify()
    assert_true(polynomial_from_json(encoded) == Ok(p))
  }
  // 非规范的有效输入经公共构造规则排序、去零；零系数项不代表随机输入。
  assert_true(
    polynomial_from_json(
      "{\"terms\":[{\"coefficient\":0,\"factors\":[\"b\",\"a\"]}]}",
    ) ==
    Ok(constant(0).unwrap()),
  )
  assert_true(
    polynomial_from_json("{\"terms\":[]}") == Ok(constant(0).unwrap()),
  )
}

///|
// 拒绝语法、重复键、超长文本、未知/缺失字段、错误类型与所有域上限。
test "polynomial_from_json rejects malformed and out-of-domain input" {
  assert_true(codec_poly_error("") == "invalid JSON")
  assert_true(codec_poly_error("{") == "invalid JSON")
  assert_true(codec_poly_error("{\"terms\":[],\"terms\":[]}") == "invalid JSON")
  assert_true(
    codec_poly_error(
      "{\"terms\":[{\"coefficient\":1,\"coefficient\":1,\"factors\":[\"a\"]}]}",
    ) ==
    "invalid JSON",
  )
  assert_true(
    codec_poly_error(
      "{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\"]}],\"extra\":1}",
    ) ==
    "unknown polynomial field: extra",
  )
  let huge = codec_grow(" ", 1000001)
  assert_true(huge.length() > 1000000)
  assert_true(
    polynomial_from_json(huge) == Err("JSON size limit 1000000 code units"),
  )
  for text in ["[]", "null", "1", "\"x\""] {
    assert_true(codec_poly_error(text) == "polynomial must be object")
  }
  for text in ["{}", "{\"terms\":{}}", "{\"terms\":null}", "{\"terms\":1}"] {
    assert_true(codec_poly_error(text) == "terms array required")
  }
  assert_true(codec_poly_error("{\"terms\":[1]}") == "term object required")
  assert_true(
    codec_poly_error(
      "{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\"],\"extra\":true}]}",
    ) ==
    "unknown term field: extra",
  )
  for
    term in [
      "{\"factors\":[\"a\"]}", "{\"coefficient\":\"1\",\"factors\":[\"a\"]}", "{\"coefficient\":true,\"factors\":[\"a\"]}",
      "{\"coefficient\":null,\"factors\":[\"a\"]}",
    ] {
    assert_true(
      codec_poly_error("{\"terms\":[" + term + "]}") == "coefficient required",
    )
  }
  for coefficient in ["-1", "1.5", "1000000001", "1e100"] {
    assert_true(
      codec_poly_error(
        "{\"terms\":[{\"coefficient\":" +
        coefficient +
        ",\"factors\":[\"a\"]}]}",
      ) ==
      "invalid coefficient",
    )
  }
  for
    term in [
      "{\"coefficient\":1}", "{\"coefficient\":1,\"factors\":null}", "{\"coefficient\":1,\"factors\":\"a\"}",
    ] {
    assert_true(
      codec_poly_error("{\"terms\":[" + term + "]}") == "factors required",
    )
  }
  assert_true(
    codec_poly_error("{\"terms\":[{\"coefficient\":1,\"factors\":[1]}]}") ==
    "token must be string",
  )
  assert_true(
    codec_poly_error("{\"terms\":[{\"coefficient\":1,\"factors\":[\"\"]}]}") ==
    "empty token",
  )
  let factors = Array::makei(65, i => "\"f" + i.to_string() + "\"").join(",")
  assert_true(
    codec_poly_error(
      "{\"terms\":[{\"coefficient\":1,\"factors\":[" + factors + "]}]}",
    ) ==
    "degree limit 64",
  )
  let terms = Array::makei(4097, i => {
    "{\"coefficient\":1,\"factors\":[\"u" + i.to_string() + "\"]}"
  }).join(",")
  assert_true(
    codec_poly_error("{\"terms\":[" + terms + "]}") == "term limit 4096",
  )
}

///|
// 普通/零列/自连接重复因子/Unicode 关系往返；等价非规范输入先归并排序。
test "relation_from_json round-trips and normalizes relations" {
  let weird = "客户\"\\\n😀"
  let orders = source(
    ["客户", "备注"],
    [["Ada", "line1\n\"quoted\""], [weird, "来源\\末端"]],
    ["o1", weird],
  ).unwrap()
  let same_token = relation(["x"], [
    {
      cells: [weird],
      annotation: polynomial([{ coefficient: 3, factors: [weird, weird], }]).unwrap(),
    },
  ]).unwrap()
  let zero_columns = relation([], [
    { cells: [], annotation: token("row").unwrap(), },
  ]).unwrap()
  let no_rows = relation(["empty"], []).unwrap()
  let variants : Array[Relation] = [orders, same_token, zero_columns, no_rows]
  for r in variants {
    let encoded = @json.to_json(r).stringify()
    assert_true(relation_from_json(encoded) == Ok(r))
  }
  let raw = "{\"columns\":[\"v\"],\"rows\":[{\"cells\":[\"same\"],\"annotation\":{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\"]}]}},{\"cells\":[\"same\"],\"annotation\":{\"terms\":[{\"coefficient\":1,\"factors\":[\"b\"]}]}},{\"cells\":[\"gone\"],\"annotation\":{\"terms\":[]}}]}"
  let expected = relation(["v"], [
    {
      cells: ["same"],
      annotation: polynomial([
        { coefficient: 1, factors: ["a"], },
        { coefficient: 1, factors: ["b"], },
      ]).unwrap(),
    },
  ]).unwrap()
  assert_true(relation_from_json(raw) == Ok(expected))
  let decoded = relation_from_json(raw).unwrap()
  assert_true(decoded.rows.length() == 1)
  assert_true(decoded.rows[0].annotation == expected.rows[0].annotation)
  assert_true(
    relation_from_json(@json.to_json(expected).stringify()) == Ok(expected),
  )
}

///|
// 关系 JSON 的每个层级都拒绝重复键、未知/缺失字段、错误类型、超限与溢出。
test "relation_from_json rejects malformed structural and domain input" {
  assert_true(codec_rel_error("") == "invalid JSON")
  assert_true(
    codec_rel_error("{\"columns\":[],\"columns\":[],\"rows\":[]}") ==
    "invalid JSON",
  )
  assert_true(
    codec_rel_error(
      "{\"columns\":[],\"rows\":[{\"cells\":[],\"cells\":[],\"annotation\":{\"terms\":[]}}]}",
    ) ==
    "invalid JSON",
  )
  assert_true(
    codec_rel_error(codec_grow(" ", 1000001)) ==
    "JSON size limit 1000000 code units",
  )
  for text in ["[]", "null", "1", "\"x\""] {
    assert_true(codec_rel_error(text) == "relation must be object")
  }
  assert_true(
    codec_rel_error("{\"columns\":[],\"rows\":[],\"extra\":1}") ==
    "unknown relation field: extra",
  )
  assert_true(codec_rel_error("{\"rows\":[]}") == "relation columns required")
  for columns in ["null", "{}", "1"] {
    assert_true(
      codec_rel_error("{\"columns\":" + columns + ",\"rows\":[]}") ==
      "columns must be an array of strings",
    )
  }
  assert_true(
    codec_rel_error("{\"columns\":[1],\"rows\":[]}") ==
    "columns must be an array of strings",
  )
  assert_true(
    codec_rel_error("{\"columns\":[\"\"],\"rows\":[]}") ==
    "empty or duplicate column",
  )
  assert_true(
    codec_rel_error("{\"columns\":[\"a\",\"a\"],\"rows\":[]}") ==
    "empty or duplicate column",
  )
  assert_true(codec_rel_error("{\"columns\":[]}") == "relation rows required")
  for rows in ["null", "{}", "1", "\"rows\""] {
    assert_true(
      codec_rel_error("{\"columns\":[],\"rows\":" + rows + "}") ==
      "rows must be array",
    )
  }
  assert_true(
    codec_rel_error("{\"columns\":[],\"rows\":[1]}") == "row object required",
  )
  assert_true(
    codec_rel_error(
      "{\"columns\":[],\"rows\":[{\"cells\":[],\"annotation\":{\"terms\":[]},\"extra\":1}]}",
    ) ==
    "unknown row field: extra",
  )
  assert_true(
    codec_rel_error(
      "{\"columns\":[],\"rows\":[{\"annotation\":{\"terms\":[]}}]}",
    ) ==
    "row cells required",
  )
  for cells in ["null", "{}", "1", "\"x\"", "[1]"] {
    assert_true(
      codec_rel_error(
        "{\"columns\":[],\"rows\":[{\"cells\":" +
        cells +
        ",\"annotation\":{\"terms\":[]}}]}",
      ) ==
      "row cells must be an array of strings",
    )
  }
  assert_true(
    codec_rel_error("{\"columns\":[],\"rows\":[{\"cells\":[]}]}") ==
    "row annotation required",
  )
  for annotation in ["null", "[]", "1"] {
    assert_true(
      codec_rel_error(
        "{\"columns\":[],\"rows\":[{\"cells\":[],\"annotation\":" +
        annotation +
        "}]}",
      ) ==
      "polynomial must be object",
    )
  }
  assert_true(
    codec_rel_error(
      "{\"columns\":[],\"rows\":[{\"cells\":[],\"annotation\":{}}]}",
    ) ==
    "terms array required",
  )
  assert_true(
    codec_rel_error(
      "{\"columns\":[],\"rows\":[{\"cells\":[],\"annotation\":{\"terms\":[{\"coefficient\":-1,\"factors\":[\"a\"]}]}}]}",
    ) ==
    "invalid coefficient",
  )
  assert_true(
    codec_rel_error(
      "{\"columns\":[],\"rows\":[{\"cells\":[],\"annotation\":{\"terms\":[],\"extra\":0}}]}",
    ) ==
    "unknown polynomial field: extra",
  )
  assert_true(
    codec_rel_error(
      "{\"columns\":[\"a\"],\"rows\":[{\"cells\":[],\"annotation\":{\"terms\":[]}}]}",
    ) ==
    "row width mismatch",
  )
  let overflow = "{\"columns\":[\"x\"],\"rows\":[{\"cells\":[\"v\"],\"annotation\":{\"terms\":[{\"coefficient\":1000000000,\"factors\":[\"a\"]}]}},{\"cells\":[\"v\"],\"annotation\":{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\"]}]}}]}"
  assert_true(codec_rel_error(overflow) == "coefficient overflow")
  let columns = Array::makei(65, i => "\"c" + i.to_string() + "\"").join(",")
  assert_true(
    codec_rel_error("{\"columns\":[" + columns + "],\"rows\":[]}") ==
    "relation limit: 64 columns / 4096 rows",
  )
  let rows = Array::makei(4097, _ => {
    "{\"cells\":[\"v\"],\"annotation\":{\"terms\":[]}}"
  }).join(",")
  assert_true(
    codec_rel_error("{\"columns\":[\"x\"],\"rows\":[" + rows + "]}") ==
    "relation limit: 64 columns / 4096 rows",
  )
}

///|
// 批处理协议封闭字段：常见拼写错误失败关闭，合法旧字段及新开关均可组合。
test "batch JSON rejects unknown fields and exposes inspection priorities" {
  let typo_cases = [
    ("\"protected_token\":[\"b\"]", "protected_token"),
    ("\"removal_cost\":{\"a\":2}", "removal_cost"),
    ("\"include_probabilty_impacts\":true", "include_probabilty_impacts"),
    ("\"include_inspection_priority\":true", "include_inspection_priority"),
    ("\"required_token\":[\"a\"]", "required_token"),
    ("\"plan_limits\":2", "plan_limits"),
    ("\"unknown\":1", "unknown"),
  ]
  for pair in typo_cases {
    let (extra, field) = pair
    let output = process_json("[" + codec_base_open() + "," + extra + "}]")
    assert_false(output.contains("\"result\""))
    assert_true(codec_json_error(output) == "unknown request field: " + field)
  }
  let bad_term = process_json(
    "[{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\"],\"note\":1}],\"weights\":{\"a\":0.5}}]",
  )
  assert_true(codec_json_error(bad_term) == "unknown term field: note")
  let misspelled_factor = process_json(
    "[{\"terms\":[{\"coefficient\":1,\"factor\":[\"a\"]}],\"weights\":{\"a\":0.5}}]",
  )
  assert_true(
    codec_json_error(misspelled_factor) == "unknown term field: factor",
  )
  // 第一项合法，第二项有未知字段：不返回第一项的部分结果。
  let rejected_batch = process_json(
    "[" +
    codec_base_open() +
    "},{\"terms\":[],\"weights\":{},\"protected_tokens\":[\"x\"]}]",
  )
  assert_true(
    codec_json_error(rejected_batch) ==
    "max_plan_cost required for deletion plan analysis",
  )
  assert_false(rejected_batch.contains("\"result\""))
  let base_close = "}"
  let plain = "[" + codec_base_open() + base_close + "]"
  let false_flag = process_json(
    "[" + codec_base_open() + ",\"include_inspection_priorities\":false}]",
  )
  assert_true(process_json(plain) == false_flag)
  let output = process_json(
    "[" + codec_base_open() + ",\"include_inspection_priorities\":true}]",
  )
  let items = codec_items(output)
  assert_true(items.length() == 1)
  assert_false(output.contains("conditional_probability"))
  match codec_field(items[0], "inspection_priorities") {
    Array(ranked) => {
      assert_true(ranked.length() == 3)
      let names = ranked.map(x => codec_text(x, "token"))
      assert_true(names == ["a", "b", "c"])
      let expected = [0.0676, 0.0384, 0.0144]
      let priors = [0.5, 0.4, 0.2]
      let present = [0.52, 0.5, 0.5]
      let absent = [0.0, 0.1, 0.2]
      for i in 0..<3 {
        // JSON 数字经过十进制文本往返；15 位有效数字误差界远小于此容差。
        assert_true(
          (codec_number(ranked[i], "prior") - priors[i]).abs() <= 1.0e-14,
        )
        assert_true(
          (codec_number(ranked[i], "present") - present[i]).abs() <= 1.0e-14,
        )
        assert_true(
          (codec_number(ranked[i], "absent") - absent[i]).abs() <= 1.0e-14,
        )
        assert_true(
          (codec_number(ranked[i], "expected_variance_reduction") - expected[i]).abs() <=
          1.0e-14,
        )
      }
    }
    _ => fail("inspection_priorities missing")
  }
  let conditioned = process_json(
    "[" +
    codec_base_open() +
    ",\"evidence\":{\"b\":true},\"include_inspection_priorities\":true}]",
  )
  let conditioned_items = codec_items(conditioned)
  assert_true(conditioned_items.length() == 1)
  assert_true(conditioned.contains("conditional_probability"))
  match codec_field(conditioned_items[0], "inspection_priorities") {
    Array(ranked) => {
      assert_true(ranked.map(x => codec_text(x, "token")) == ["a", "c"])
      assert_true(
        (codec_number(ranked[0], "expected_variance_reduction") - 0.25).abs() <=
        1.0e-14,
      )
      assert_true(codec_number(ranked[1], "delta") == 0.0)
    }
    _ => fail("conditioned inspection_priorities missing")
  }
  let bad_flag = process_json(
    "[" + codec_base_open() + ",\"include_inspection_priorities\":1}]",
  )
  assert_true(
    codec_json_error(bad_flag) ==
    "include_inspection_priorities must be boolean",
  )
  let bad_evidence = process_json(
    "[" +
    codec_base_open() +
    ",\"evidence\":{\"ghost\":true},\"include_inspection_priorities\":true}]",
  )
  assert_true(codec_json_error(bad_evidence) == "unknown evidence token: ghost")
  assert_false(bad_evidence.contains("\"result\""))
  // 一个请求同时启用所有合法扩展字段，确认允许列表没有漏项或互相干扰。
  let all_fields = "{\"terms\":[{\"coefficient\":1,\"factors\":[\"a\",\"b\"]},{\"coefficient\":1,\"factors\":[\"a\",\"c\"]},{\"coefficient\":1,\"factors\":[\"b\",\"c\"]}],\"weights\":{\"a\":0.5,\"b\":0.4,\"c\":0.2},\"evidence\":{\"c\":true},\"include_probability_impacts\":true,\"include_inspection_priorities\":true,\"max_plan_cost\":3,\"removal_costs\":{\"a\":2},\"protected_tokens\":[\"b\"],\"required_tokens\":[\"a\"],\"plan_limit\":2,\"max_deletions\":2}"
  let full = process_json("[" + all_fields + "]")
  for
    key in [
      "conditional_probability", "probability_impacts", "inspection_priorities",
      "deletion_plans", "minimal_deletions",
    ] {
    assert_true(full.contains("\"" + key + "\""))
  }
  let full_items = codec_items(full)
  assert_true(full_items.length() == 1)
  match codec_field(full_items[0], "deletion_plans") {
    Array(plans) => {
      assert_true(plans.length() == 1)
      match codec_field(plans[0], "removed") {
        Array(tokens) => assert_true(tokens.length() == 2)
        _ => fail("removed missing")
      }
    }
    _ => fail("deletion_plans missing")
  }
}
