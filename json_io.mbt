///|
/// JSON adapter for deterministic batch evaluation. Not a SQL parser.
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
    out.push(
      Json::object({
        "polynomial": @json.to_json(p),
        "evaluation": @json.to_json(value),
        "probability": @json.to_json(prob),
        "witnesses": @json.to_json(minimal),
      }),
    )
  }
  Ok(@json.to_json(out))
}
