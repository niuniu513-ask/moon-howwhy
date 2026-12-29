///|
/// JSON 适配层：把一批多项式求值请求解码、交给库计算，再编码成 JSON。
///
/// 这不是 SQL 解析器，也不接受关系代数表达式；请求里只有规范项与权重。
/// 单个请求形如 {"terms":[{"coefficient":1,"factors":["a","b"]}],"weights":{"a":0.5,"b":0.5}}，
/// 数组最长 1000 项，输入文本最长 1,000,000 UTF-16 code units，重复键直接拒绝。
/// 任一项失败时整个批次返回 {"ok":false,"error":...}，不返回部分结果。
/// 输出包含规范化后的 polynomial、evaluation（期望重数）、probability（事件概率）、
/// witnesses（全部包含最小来源集）、smallest_witness（最短一组）、tokens 与 impacts。
/// 可选扩展字段：evidence 返回 conditional_probability；include_probability_impacts（严格结构）
/// 返回 probability_impacts；max_plan_cost 触发预算内删除方案 deletion_plans。
/// 未提供扩展字段时输出与旧版本完全相同，便于既有调用方无痛升级。
pub fn process_json(text : String) -> String {
  match parse_document(text) {
    Ok(document) =>
      match decode(document) {
        Ok(value) =>
          Json::object({ "ok": Json::boolean(true), "result": value }).stringify()
        Err(e) =>
          Json::object({ "ok": Json::boolean(false), "error": Json::string(e) }).stringify()
      }
    Err(e) =>
      Json::object({ "ok": Json::boolean(false), "error": Json::string(e) }).stringify()
  }
}

///|
/// 解析一个 JSON 文档；拒绝超长输入、非法语法和任意层级的重复键。
fn parse_document(text : String) -> Result[Json, String] {
  if text.length() > 1000000 {
    return Err("JSON size limit 1000000 code units")
  }
  let parsed = @json.parse(text, reject_duplicate_keys=true) catch {
    _ => return Err("invalid JSON")
  }
  Ok(parsed)
}

///|
/// 解码规范多项式的 JSON 文本，例如 @json.to_json(p).stringify()。
///
/// 接受 {"terms":[{"coefficient":1,"factors":["a"]}]} 的结构。拒绝重复键、
/// 未知字段、缺字段、错误类型、非法系数和超限计算量；结果经 polynomial
/// 校验并规范化，非规范输入可能得到排序合并后的等价多项式。错误时不返回
/// 部分结果。文本上限与批处理相同：1,000,000 UTF-16 code units。
pub fn polynomial_from_json(text : String) -> Result[Polynomial, String] {
  let value = match parse_document(text) {
    Ok(value) => value
    Err(e) => return Err(e)
  }
  decode_polynomial(value)
}

///|
/// 解码关系的 JSON 文本，例如 @json.to_json(r).stringify()。
///
/// 结构为 {"columns":[...],"rows":[{"cells":[...],"annotation":
/// {"terms":[...]}}]}。拒绝重复键、未知字段、缺字段、错误类型、行宽不符、
/// 非法多项式以及超过 64 列或 4096 行的输入；结果经 relation 规范化，合并
/// 相同元组并丢弃零注释行。错误时不返回部分关系。文本上限为 1,000,000
/// UTF-16 code units。
pub fn relation_from_json(text : String) -> Result[Relation, String] {
  let value = match parse_document(text) {
    Ok(value) => value
    Err(e) => return Err(e)
  }
  let root = match value {
    Object(fields) => fields
    _ => return Err("relation must be object")
  }
  match check_fields(root, ["columns", "rows"], "relation") {
    Ok(_) => ()
    Err(e) => return Err(e)
  }
  let raw_columns = match root.get("columns") {
    Some(value) => value
    None => return Err("relation columns required")
  }
  let columns = match decode_string_array(raw_columns, "columns") {
    Ok(value) => value
    Err(e) => return Err(e)
  }
  let raw_rows = match root.get("rows") {
    Some(Array(items)) => items
    Some(_) => return Err("rows must be array")
    None => return Err("relation rows required")
  }
  let rows : Array[Row] = []
  for item in raw_rows {
    let fields = match item {
      Object(fields) => fields
      _ => return Err("row object required")
    }
    match check_fields(fields, ["cells", "annotation"], "row") {
      Ok(_) => ()
      Err(e) => return Err(e)
    }
    let raw_cells = match fields.get("cells") {
      Some(value) => value
      None => return Err("row cells required")
    }
    let cells = match decode_string_array(raw_cells, "row cells") {
      Ok(value) => value
      Err(e) => return Err(e)
    }
    let raw_annotation = match fields.get("annotation") {
      Some(value) => value
      None => return Err("row annotation required")
    }
    let annotation = match decode_polynomial(raw_annotation) {
      Ok(value) => value
      Err(e) => return Err(e)
    }
    rows.push({ cells, annotation, })
  }
  relation(columns, rows)
}

///|
/// 解码结构化多项式对象，并经公共构造入口校验与规范化。
fn decode_polynomial(value : Json) -> Result[Polynomial, String] {
  let fields = match value {
    Object(fields) => fields
    _ => return Err("polynomial must be object")
  }
  match check_fields(fields, ["terms"], "polynomial") {
    Ok(_) => ()
    Err(e) => return Err(e)
  }
  let raw = match fields.get("terms") {
    Some(Array(items)) => items
    _ => return Err("terms array required")
  }
  let terms = match decode_terms(raw) {
    Ok(terms) => terms
    Err(e) => return Err(e)
  }
  polynomial(terms)
}

///|
/// 封闭对象字段集合；未知字段返回错误，防止拼写错误被静默忽略。
fn check_fields(
  fields : Map[String, Json],
  allowed : Array[String],
  label : String,
) -> Result[Unit, String] {
  for name, _ in fields {
    if !allowed.contains(name) {
      return Err("unknown " + label + " field: " + name)
    }
  }
  Ok(())
}

///|
/// 解码 terms 数组的单项结构；值的域约束由 polynomial 统一执行。
fn decode_terms(raw : Array[Json]) -> Result[Array[Term], String] {
  let terms : Array[Term] = []
  for v in raw {
    let t = match v {
      Object(t) => t
      _ => return Err("term object required")
    }
    match check_fields(t, ["coefficient", "factors"], "term") {
      Ok(_) => ()
      Err(e) => return Err(e)
    }
    let coefficient = match t.get("coefficient") {
      Some(Number(n, ..)) =>
        if n >= 0.0 && n <= 1000000000.0 && n.to_int().to_double() == n {
          n.to_int()
        } else {
          return Err("invalid coefficient")
        }
      _ => return Err("coefficient required")
    }
    let raw_f = match t.get("factors") {
      Some(Array(a)) => a
      _ => return Err("factors required")
    }
    let factors : Array[String] = []
    for f in raw_f {
      match f {
        String(s) => factors.push(s)
        _ => return Err("token must be string")
      }
    }
    terms.push({ coefficient, factors, })
  }
  Ok(terms)
}

///|
/// 解码请求数组并逐项计算。
///
/// 系数必须是 0..10^9 的整数，权重必须是数值；所有域错误都转成字符串，
/// 由 process_json 包成 ok=false 的响应，绝不吞掉错误返回半份结果。
fn decode(value : Json) -> Result[Json, String] {
  let items = match value {
    Array(items) => items
    _ => return Err("expected array of requests")
  }
  if items.length() > 1000 {
    return Err("batch limit 1000")
  }
  let out : Array[Json] = []
  for item in items {
    let m = match item {
      Object(m) => m
      _ => return Err("request must be object")
    }
    match
      check_fields(
        m,
        [
          "terms", "weights", "evidence", "include_probability_impacts", "include_inspection_priorities",
          "max_plan_cost", "removal_costs", "protected_tokens", "required_tokens",
          "plan_limit", "max_deletions",
        ],
        "request",
      ) {
      Ok(_) => ()
      Err(e) => return Err(e)
    }
    let raw = match m.get("terms") {
      Some(Array(a)) => a
      _ => return Err("terms array required")
    }
    let terms = match decode_terms(raw) {
      Ok(terms) => terms
      Err(e) => return Err(e)
    }
    let p = match polynomial(terms) {
      Ok(p) => p
      Err(e) => return Err(e)
    }
    let weights : Map[String, Double] = Map([])
    match m.get("weights") {
      Some(Object(w)) =>
        for k, v in w {
          match v {
            Number(n, ..) => weights[k] = n
            _ => return Err("weight must be numeric")
          }
        }
      _ => return Err("weights required")
    }
    let value = match evaluate(p, weights) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
    let prob = match probability(p, weights) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
    let minimal = match witnesses(p) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
    let shortest : Json = match smallest_witness(p) {
      Ok(x) => @json.to_json(x)
      Err(_) => @json.to_json(([] : Array[String]))
    }
    let names = match tokens(p) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
    let ranked = match impacts(p) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
    let result = {
      "polynomial": @json.to_json(p),
      "evaluation": @json.to_json(value),
      "probability": @json.to_json(prob),
      "witnesses": @json.to_json(minimal),
      "smallest_witness": shortest,
      "tokens": @json.to_json(names),
      "impacts": @json.to_json(ranked),
    }
    match m.get("evidence") {
      None => ()
      Some(raw_evidence) => {
        let evidence = match decode_evidence(raw_evidence) {
          Ok(value) => value
          Err(e) => return Err(e)
        }
        let conditional = match conditional_probability(p, weights, evidence) {
          Ok(value) => value
          Err(e) => return Err(e)
        }
        result["conditional_probability"] = @json.to_json(conditional)
      }
    }
    match m.get("include_probability_impacts") {
      None => ()
      Some(True) => {
        let attribution = match probability_impacts(p, weights) {
          Ok(value) => value
          Err(e) => return Err(e)
        }
        result["probability_impacts"] = @json.to_json(attribution)
      }
      Some(False) => ()
      Some(_) => return Err("include_probability_impacts must be boolean")
    }
    match m.get("include_inspection_priorities") {
      None => ()
      Some(True) => {
        let evidence : Map[String, Bool] = match m.get("evidence") {
          None => Map([])
          Some(raw_evidence) =>
            match decode_evidence(raw_evidence) {
              Ok(value) => value
              Err(e) => return Err(e)
            }
        }
        let priorities = match inspection_priorities(p, weights, evidence) {
          Ok(value) => value
          Err(e) => return Err(e)
        }
        result["inspection_priorities"] = @json.to_json(priorities)
      }
      Some(False) => ()
      Some(_) => return Err("include_inspection_priorities must be boolean")
    }
    if m.contains("max_plan_cost") {
      let max_plan_cost = match m.get("max_plan_cost") {
        Some(value) =>
          match decode_integer(value, 0, 1000000000, "max_plan_cost") {
            Ok(cost) => cost
            Err(e) => return Err(e)
          }
        None => return Err("max_plan_cost required")
      }
      let removal_costs : Map[String, Int32] = match m.get("removal_costs") {
        None => Map([])
        Some(value) =>
          match decode_removal_costs(value) {
            Ok(costs) => costs
            Err(e) => return Err(e)
          }
      }
      let protected_tokens : Array[String] = match m.get("protected_tokens") {
        None => []
        Some(value) =>
          match decode_string_array(value, "protected_tokens") {
            Ok(tokens) => tokens
            Err(e) => return Err(e)
          }
      }
      let required_tokens : Array[String] = match m.get("required_tokens") {
        None => []
        Some(value) =>
          match decode_string_array(value, "required_tokens") {
            Ok(tokens) => tokens
            Err(e) => return Err(e)
          }
      }
      let plan_limit = match m.get("plan_limit") {
        None => 8
        Some(value) =>
          match decode_integer(value, 1, 64, "plan_limit") {
            Ok(number) => number
            Err(e) => return Err(e)
          }
      }
      let plans = match
        best_deletion_plans(
          p, removal_costs, protected_tokens, required_tokens, max_plan_cost, plan_limit,
        ) {
        Ok(value) => value
        Err(e) => return Err(e)
      }
      result["deletion_plans"] = @json.to_json(plans)
    } else if m.contains("removal_costs") ||
      m.contains("protected_tokens") ||
      m.contains("required_tokens") ||
      m.contains("plan_limit") {
      return Err("max_plan_cost required for deletion plan analysis")
    }
    match m.get("max_deletions") {
      None => ()
      Some(Number(n, ..)) if n >= 0.0 &&
        n <= 16.0 &&
        n.to_int().to_double() == n =>
        match minimal_deletions(p, n.to_int()) {
          Ok(sets) => result["minimal_deletions"] = @json.to_json(sets)
          Err(e) => return Err(e)
        }
      Some(_) => return Err("max_deletions must be an integer in 0..16")
    }
    out.push(Json::object(result))
  }
  Ok(@json.to_json(out))
}

///|
/// 解析精确整数并检查闭区间；JSON 只接受整数值的 Number，不接受字符串或布尔。
fn decode_integer(
  value : Json,
  low : Int32,
  high : Int32,
  label : String,
) -> Result[Int32, String] {
  match value {
    Number(n, ..) =>
      if n >= low.to_double() &&
        n <= high.to_double() &&
        n.to_int().to_double() == n {
        Ok(n.to_int())
      } else {
        Err(
          label +
          " must be an integer in " +
          low.to_string() +
          ".." +
          high.to_string(),
        )
      }
    _ =>
      Err(
        label +
        " must be an integer in " +
        low.to_string() +
        ".." +
        high.to_string(),
      )
  }
}

///|
/// 解析 evidence 对象：值必须是 JSON 布尔，不能是 0/1 或字符串。
fn decode_evidence(value : Json) -> Result[Map[String, Bool], String] {
  let evidence : Map[String, Bool] = Map([])
  match value {
    Object(fields) => {
      for name, raw in fields {
        match raw {
          True => evidence[name] = true
          False => evidence[name] = false
          _ => return Err("evidence value for " + name + " must be boolean")
        }
      }
      Ok(evidence)
    }
    _ => Err("evidence must be object")
  }
}

///|
/// 解析删除成本表：键是 token，值是 1..1000000000 的整数；缺省项由规划器按 1 计。
fn decode_removal_costs(value : Json) -> Result[Map[String, Int32], String] {
  let costs : Map[String, Int32] = Map([])
  match value {
    Object(fields) => {
      for name, raw in fields {
        let cost = match decode_integer(raw, 1, 1000000000, "removal cost") {
          Ok(value) => value
          Err(e) => return Err(e)
        }
        costs[name] = cost
      }
      Ok(costs)
    }
    _ => Err("removal_costs must be object")
  }
}

///|
/// 解析字符串数组字段，保留重复项（由下游策略决定去重或解释为列表）。
fn decode_string_array(
  value : Json,
  label : String,
) -> Result[Array[String], String] {
  let out : Array[String] = []
  match value {
    Array(items) => {
      for item in items {
        match item {
          String(text) => out.push(text)
          _ => return Err(label + " must be an array of strings")
        }
      }
      Ok(out)
    }
    _ => Err(label + " must be an array of strings")
  }
}
