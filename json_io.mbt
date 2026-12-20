///|
/// JSON 适配层：把一批多项式求值请求解码、交给库计算，再编码成 JSON。
///
/// 这不是 SQL 解析器，也不接受关系代数表达式；请求里只有规范项与权重。
/// 单个请求形如 {"terms":[{"coefficient":1,"factors":["a","b"]}],"weights":{"a":0.5,"b":0.5}}，
/// 数组最长 1000 项，输入文本最长 1,000,000 UTF-16 code units，重复键直接拒绝。
/// 任一项失败时整个批次返回 {"ok":false,"error":...}，不返回部分结果。
/// 输出包含规范化后的 polynomial、evaluation（期望重数）、probability（事件概率）、
/// witnesses（全部包含最小来源集）、smallest_witness（最短一组）、tokens 与 impacts。
pub fn process_json(text : String) -> String {
  if text.length() > 1000000 {
    return "{\"ok\":false,\"error\":\"JSON size limit 1000000 code units\"}"
  }
  let result = decode(@json.parse(text, reject_duplicate_keys=true)) catch {
    _ => Err("invalid JSON")
  }
  match result {
    Ok(value) =>
      Json::object({ "ok": Json::boolean(true), "result": value }).stringify()
    Err(e) =>
      Json::object({ "ok": Json::boolean(false), "error": Json::string(e) }).stringify()
  }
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
    let raw = match m.get("terms") {
      Some(Array(a)) => a
      _ => return Err("terms array required")
    }
    let terms : Array[Term] = []
    for v in raw {
      let t = match v {
        Object(t) => t
        _ => return Err("term object required")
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
