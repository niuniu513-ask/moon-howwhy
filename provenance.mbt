///|
/// 一条推导（单项式）：系数表示 bag 重数，factors 记录这次推导用到的输入记录 token。
///
/// 重复出现的因子（如 ["a", "a"]）表示同一条输入记录被使用了两次；
/// 它不等价于 a，求导时会产生系数 2。构造后应由 polynomial / token /
/// constant 交给规范化处理，不要依赖调用方给出的因子顺序。
#derive(Eq, ToJson)
pub(all) struct Term {
  coefficient : Int32
  factors : Array[String]
}

///|
/// 非负整数系数的规范多项式，是本库的核心注释类型。
///
/// 不变式（由 canonical 维护）：
/// - 系数落在 0..10^9，系数为 0 的项被丢弃；
/// - 因子按字典序升序，单项式按因子序列字典序升序；
/// - 相同因子序列的项已合并，因此 a*b + a*b 规范化为 2*a*b；
/// - 最多 4096 项，单项次数最多 64。
///
/// 构造入口是 token、constant、polynomial、add、multiply；
/// 这些函数都返回 Result，超限时报错而不是截断结果。
#derive(Eq, ToJson)
pub(all) struct Polynomial {
  terms : Array[Term]
}

///|
/// 一条输入记录的影响计数，用于回答「先查哪条记录」。
///
/// count 等于含该 token 的推导条数（按系数与重复使用计），即
/// derivative(p, token) 在全 1 代入下的值。字段名与 JSON 输出保持一致。
#derive(Eq, ToJson)
pub(all) struct Impact {
  token : String
  count : Int32
}

///|
/// 规范化：合并同类项、排序、校验上限。
///
/// 这是唯一的规范化入口，其它公开操作在计算前都会重新调用它，
/// 因此调用方手工拼出的 Polynomial 也会被重新校验并复制数组。
fn canonical(terms : Array[Term]) -> Result[Polynomial, String] {
  if terms.length() > 65536 {
    return Err("term work limit")
  }
  let out : Array[Term] = []
  for term in terms {
    if term.coefficient < 0 || term.coefficient > 1000000000 {
      return Err("coefficient outside 0..1000000000")
    }
    if term.factors.length() > 64 {
      return Err("degree limit 64")
    }
    if term.coefficient == 0 {
      continue
    }
    let factors = term.factors.copy()
    for factor in factors {
      if factor == "" {
        return Err("empty token")
      }
    }
    factors.sort_by((a, b) => a.lexical_compare(b))
    let mut found = false
    for i = 0; i < out.length(); i = i + 1 {
      if out[i].factors == factors {
        if out[i].coefficient > 1000000000 - term.coefficient {
          return Err("coefficient overflow")
        }
        out[i] = {
          coefficient: out[i].coefficient + term.coefficient,
          factors,
        }
        found = true
        break
      }
    }
    if !found {
      if out.length() >= 4096 {
        return Err("term limit 4096")
      }
      out.push({ coefficient: term.coefficient, factors, })
    }
  }
  out.sort_by((a, b) => compare_factors(a.factors, b.factors))
  Ok({ terms: out, })
}

///|
/// 按字典序比较两个因子序列，用于规范排序；先比公共前缀，再比长度。
fn compare_factors(a : Array[String], b : Array[String]) -> Int32 {
  for i = 0; i < a.length() && i < b.length(); i = i + 1 {
    let c = a[i].lexical_compare(b[i])
    if c != 0 {
      return c
    }
  }
  a.length().compare(b.length())
}

///|
/// 由若干单项式构造规范多项式，是 Term 数组的公开入口。
///
/// 系数为 0 的项被丢弃；相同因子序列合并并检查系数上限。
/// 超过 4096 项、单项次数超过 64、系数越界或 token 为空串时返回 Err。
/// 例：polynomial([{ coefficient: 1, factors: ["o1", "s1"] }]) 得到单条推导 o1*s1。
pub fn polynomial(terms : Array[Term]) -> Result[Polynomial, String] {
  canonical(terms)
}

///|
/// 单个输入记录的注释：token("o1") 表示「结果仅由记录 o1 推出」。
///
/// 空串 token 会被拒绝，因为空串在关系列名与 JSON 适配层中同样非法。
pub fn token(name : String) -> Result[Polynomial, String] {
  canonical([{ coefficient: 1, factors: [name], }])
}

///|
/// 常数多项式。constant(0) 是加法单位元（删除后为空的行），
/// constant(1) 是无条件成立（例如零列关系的唯一行）。
pub fn constant(value : Int32) -> Result[Polynomial, String] {
  canonical([{ coefficient: value, factors: [], }])
}

///|
/// 半环加法：并集语义，同一结果的替代推导相加。
///
/// 结果重新规范化，因此 add(a, b) 与 add(b, a) 相等。系数之和超过
/// 10^9、项数超过 4096 时返回 Err。
pub fn add(a : Polynomial, b : Polynomial) -> Result[Polynomial, String] {
  let terms = a.terms.copy()
  for t in b.terms {
    terms.push(t)
  }
  canonical(terms)
}

///|
/// 半环乘法：连接语义，两边推导逐项相乘，因子序列拼接。
///
/// 同一 token 在两侧出现时因子会重复（a*a），这是自连接与重复使用的
/// 正确表示，不要提前去重。乘积工作项数超过 65536、系数溢出或结果超过
/// 4096 项时返回 Err。
pub fn multiply(a : Polynomial, b : Polynomial) -> Result[Polynomial, String] {
  let a = match canonical(a.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let b = match canonical(b.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  if a.terms.length() * b.terms.length() > 65536 {
    return Err("product work limit 65536")
  }
  let terms : Array[Term] = []
  for x in a.terms {
    for y in b.terms {
      if x.coefficient > 1000000000 / y.coefficient {
        return Err("coefficient overflow")
      }
      let factors = x.factors.copy()
      for f in y.factors {
        factors.push(f)
      }
      terms.push({ coefficient: x.coefficient * y.coefficient, factors, })
    }
  }
  canonical(terms)
}

///|
/// 半环同态代入：把每个 token 映射为非负实数后求和，得到期望重数。
///
/// 若把每个权重当作该记录独立出现的概率，evaluate 给出的是结果的期望
/// 条数（bag 计数），不是「结果是否存在」的概率：a*b + a*c 在三个权重
/// 都是 0.5 时得到 0.5，而事件概率是 0.375（两条推导共享 a，不能相加）。
/// 需要事件概率请用 probability。
///
/// 权重必须是非负有限数（上界 1e100），缺失 token、NaN、负数或中间结果
/// 溢出时返回 Err。
pub fn evaluate(
  p : Polynomial,
  weights : Map[String, Double],
) -> Result[Double, String] {
  let p = match canonical(p.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let mut sum = 0.0
  for t in p.terms {
    let mut value = t.coefficient.to_double()
    for f in t.factors {
      let w = match weights.get(f) {
        Some(w) => w
        None => return Err("missing token: " + f)
      }
      if w.is_nan() || w < 0.0 || w > 1.0e100 {
        return Err("invalid nonnegative weight")
      }
      value = value * w
      if value > 1.0e300 {
        return Err("evaluation overflow")
      }
    }
    sum = sum + value
    if sum > 1.0e300 {
      return Err("evaluation overflow")
    }
  }
  Ok(sum)
}

///|
/// 形式偏导 dp/dname：对每条含该 token 的单项式，系数乘以出现次数，
/// 并去掉一个该因子。a*a 求导得到 2*a，保留「同一条记录被用两次」的事实。
///
/// 全 1 代入后等于该记录参与的推导条数，见 influence。
pub fn derivative(p : Polynomial, name : String) -> Result[Polynomial, String] {
  let p = match canonical(p.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let terms : Array[Term] = []
  for t in p.terms {
    let mut count = 0
    let factors : Array[String] = []
    for f in t.factors {
      if f == name {
        count = count + 1
      }
      if f != name || count != 1 {
        factors.push(f)
      }
    }
    if count > 0 {
      if t.coefficient > 1000000000 / count {
        return Err("derivative coefficient overflow")
      }
      terms.push({ coefficient: t.coefficient * count, factors, })
    }
  }
  canonical(terms)
}

///|
/// 布尔删除语义：删除若干 token 后，是否仍存在一条完全不使用它们的推导。
///
/// 只看支持（support），不看重数；等价于 delete_tokens 后结果非空。
/// 返回 Ok(false) 表示结果消失，Ok(true) 表示仍有替代来源。
pub fn survives(
  p : Polynomial,
  removed : Array[String],
) -> Result[Bool, String] {
  let p = match canonical(p.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  for t in p.terms {
    let mut alive = true
    for f in t.factors {
      if removed.contains(f) {
        alive = false
        break
      }
    }
    if alive {
      return Ok(true)
    }
  }
  Ok(false)
}

///|
/// 包含意义下的最小充分来源集合（inclusion-minimal witnesses）。
///
/// 每个来源集是一条推导所用的去重 token 集合；若某个候选是另一个候选的
/// 真超集，它就不是最小充分集。同一集合只出现一次，结果按首次出现顺序返回。
///
/// 这不是「基数最小」的来源集：a*b 与 c 两条推导会返回 [["a","b"],["c"]]，
/// 二者都是最小充分集。需要单条最短解释时用 smallest_witness。
/// 空多项式（没有任何推导）返回空数组，不报错。
pub fn witnesses(p : Polynomial) -> Result[Array[Array[String]], String] {
  let p = match canonical(p.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let candidates : Array[Array[String]] = []
  for t in p.terms {
    let set : Array[String] = []
    for f in t.factors {
      if !set.contains(f) {
        set.push(f)
      }
    }
    if !candidates.contains(set) {
      candidates.push(set)
    }
  }
  let result : Array[Array[String]] = []
  for a in candidates {
    let mut minimal = true
    for b in candidates {
      if b.length() < a.length() && b.all(x => a.contains(x)) {
        minimal = false
        break
      }
    }
    if minimal {
      result.push(a)
    }
  }
  Ok(result)
}

///|
/// 精确事件概率：把每个 token 视为独立事件，枚举全部可能世界后求
/// 「至少一条推导成立」的概率。
///
/// 与 evaluate 的区别是关键：a*b + a*c 在三个权重都是 0.5 时事件概率是
/// 0.375，因为两条推导共享 a，直接代入会重复计数。本函数按 token 掩码枚举
/// 2^n 个世界，逐世界判断是否至少一条推导成立，避免重复计数。
///
/// 限制：最多 16 个 token（2^16 个世界），世界数乘项数不超过 10,000,000；
/// 概率必须落在 [0,1]。常量项（无因子）在所有世界成立，因此
/// probability(constant(5)) 为 1.0。
pub fn probability(
  p : Polynomial,
  probabilities : Map[String, Double],
) -> Result[Double, String] {
  let p = match canonical(p.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let names : Array[String] = []
  for t in p.terms {
    for f in t.factors {
      if !names.contains(f) {
        names.push(f)
      }
    }
  }
  if names.length() > 16 {
    return Err("possible-world token limit 16")
  }
  let ps : Array[Double] = []
  for name in names {
    let v = match probabilities.get(name) {
      Some(v) => v
      None => return Err("missing token: " + name)
    }
    if v.is_nan() || v < 0.0 || v > 1.0 {
      return Err("probability outside [0,1]")
    }
    ps.push(v)
  }
  let mut answer = 0.0
  let masks : Array[Int32] = []
  for term in p.terms {
    let mut mask = 0
    for f in term.factors {
      match names.search(f) {
        Some(i) => mask = mask | (1 << i)
        None => ()
      }
    }
    masks.push(mask)
  }
  if masks.length() * (1 << names.length()) > 10000000 {
    return Err("possible-world work limit 10000000")
  }
  for world = 0; world < 1 << names.length(); world = world + 1 {
    let mut mass = 1.0
    for i = 0; i < names.length(); i = i + 1 {
      if (world & (1 << i)) == 0 {
        mass = mass * (1.0 - ps[i])
      } else {
        mass = mass * ps[i]
      }
    }
    if masks.any(mask => (world & mask) == mask) {
      answer = answer + mass
    }
  }
  Ok(answer)
}

///|
/// 多项式里出现过的全部 token，去重后按字典序升序返回。
///
/// 用于把注释还原成输入记录清单，或在 UI 里列出可删除候选。
/// 空多项式返回空数组。
pub fn tokens(p : Polynomial) -> Result[Array[String], String] {
  let p = match canonical(p.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let names : Array[String] = []
  for t in p.terms {
    for f in t.factors {
      if !names.contains(f) {
        names.push(f)
      }
    }
  }
  names.sort_by((a, b) => a.lexical_compare(b))
  Ok(names)
}

///|
/// 单条输入记录的影响计数：含该 token 的推导数（按系数与重复使用计），
/// 等于 derivative(p, name) 在全 1 代入下的值。
///
/// 它回答「先查哪条记录」：计数越大，删除它影响面越广。计数为 0 表示
/// 该 token 没有出现在任何推导中（例如已被删除）。累计值超过 10^9
/// 时返回 Err，与系数上限保持一致。
pub fn influence(p : Polynomial, name : String) -> Result[Int32, String] {
  let d = match derivative(p, name) {
    Ok(d) => d
    Err(e) => return Err(e)
  }
  let mut total : Int64 = 0
  for t in d.terms {
    total = total + t.coefficient.to_int64()
    if total > 1000000000L {
      return Err("influence overflow 1000000000")
    }
  }
  Ok(total.to_int())
}

///|
/// 全部 token 的影响计数，按计数降序、token 字典序升序排列。
///
/// 排序在相同计数下仍然确定，便于在测试与演示里比对输出。
pub fn impacts(p : Polynomial) -> Result[Array[Impact], String] {
  let names = match tokens(p) {
    Ok(names) => names
    Err(e) => return Err(e)
  }
  let result : Array[Impact] = []
  for name in names {
    let count = match influence(p, name) {
      Ok(c) => c
      Err(e) => return Err(e)
    }
    result.push({ token: name, count, })
  }
  result.sort_by((a, b) => {
    if a.count != b.count {
      return b.count.compare(a.count)
    }
    a.token.lexical_compare(b.token)
  })
  Ok(result)
}

///|
/// 基数最小的最小充分来源集；并列时取字典序最小的一组。
///
/// 与 witnesses 的关系：先取全部包含最小集，再按长度与字典序选一个。
/// 没有任何推导（空多项式）时返回 Err("no derivation")，因为此时不存在
/// 可以解释结果的来源集。
pub fn smallest_witness(p : Polynomial) -> Result[Array[String], String] {
  let ws = match witnesses(p) {
    Ok(ws) => ws
    Err(e) => return Err(e)
  }
  if ws.is_empty() {
    return Err("no derivation")
  }
  let mut best = ws[0]
  for i = 1; i < ws.length(); i = i + 1 {
    let candidate = ws[i]
    let shorter = candidate.length() < best.length()
    let tie = candidate.length() == best.length() &&
      compare_factors(candidate, best) < 0
    if shorter || tie {
      best = candidate
    }
  }
  Ok(best)
}
