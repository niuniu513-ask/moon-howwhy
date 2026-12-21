///|
/// 单个输入记录对「结果事件至少一条推导成立」概率的影响。
///
/// present 是把该记录视为已成立（概率固定为 1）时的事件概率；absent 是把它
/// 视为已失效（概率固定为 0）时的概率；delta = present - absent。对单调 DNF
/// 事件，delta 在数学上非负，含义是这条记录最多能改变多少事件概率。
#derive(Eq, ToJson)
pub(all) struct ProbabilityImpact {
  token : String
  present : Double
  absent : Double
  delta : Double
}

///|
/// 在已知部分记录成立与否的条件下，精确计算结果事件概率。
///
/// evidence 把 token 映射到 true（已观察成立）或 false（已观察失效）。
/// 这是 DNF 上的代数条件化，不除以 P(evidence)：
/// - 观察为 true 的因子从推导中消去；
/// - 观察为 false 的因子让整条推导失效；
/// - 剩余公式按各自独立概率交给 probability 精确计数。
/// 因此结果就是 P(结果事件 | 这些记录状态)，无需假设 evidence 的先验概率。
///
/// probabilities 只需（且会）为条件化后仍自由的 token 提供权重；固定为真或
/// 假的 token 不再参与采样，其先验权重被忽略。evidence 中未出现在原多项式
/// 的 token 视为拼写错误并返回 Err，空 evidence 等价于直接调用 probability。
/// 返回错误还包括非法概率、系数相加溢出或模型计数超预算，不返回近似值。
pub fn conditional_probability(
  p : Polynomial,
  probabilities : Map[String, Double],
  evidence : Map[String, Bool],
) -> Result[Double, String] {
  let p = match canonical(p.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let names = match tokens(p) {
    Ok(names) => names
    Err(e) => return Err(e)
  }
  for name, _ in evidence {
    if !names.contains(name) {
      return Err("unknown evidence token: " + name)
    }
  }
  let restricted = match restrict_event(p.terms, evidence) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  probability(restricted, probabilities)
}

///|
/// 按证据状态化简 DNF：固定为真的因子消去，固定为假的项丢弃。
///
/// 条件化后原本不同的项可能变得相同（例如 a*x 与 b*x 在 a=b=true 时），
/// 因此必须重新经过 polynomial 规范化来合并系数并检查溢出。
fn restrict_event(
  terms : Array[Term],
  evidence : Map[String, Bool],
) -> Result[Polynomial, String] {
  let kept : Array[Term] = []
  for term in terms {
    let factors : Array[String] = []
    let mut alive = true
    for factor in term.factors {
      match evidence.get(factor) {
        Some(true) => ()
        Some(false) => {
          alive = false
          break
        }
        None => factors.push(factor)
      }
    }
    if alive {
      kept.push({ coefficient: term.coefficient, factors, })
    }
  }
  polynomial(kept)
}

///|
/// 对每条输入记录做精确概率归因：分别固定为真/假并计算事件概率。
///
/// 与 influence 的区别：influence 数的是该记录参与多少条推导，会被重复推导
/// 和替代路径放大；本函数直接给出这条记录对最终事件概率的边际影响。例如
/// a*b + a*c 在独立等概率输入下，a 的 delta 为 0.75，b 与 c 各为 0.25。
/// 共享关系会被条件化精确消除，不把相关替代路径重复相加。
///
/// 返回按 delta 降序、token 字典序升序排列的全部记录。只接受至多 128 个
/// 不同 token 的多项式，避免逐项调用模型计数造成无界放大；输入先完整验证
/// 合法性：除空多项式外，每个出现的 token 都需要合法概率。给出的每个概率
/// 都必须在 [0,1] 且非 NaN，即使多项式为空或某个键与当前公式无关，避免把
/// 明显错误的分布静默带入归因。任何一项计数超出预算都返回 Err，不返回部分
/// 归因。token 间独立的前提与 probability 相同。
pub fn probability_impacts(
  p : Polynomial,
  probabilities : Map[String, Double],
) -> Result[Array[ProbabilityImpact], String] {
  let p = match canonical(p.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let names = match tokens(p) {
    Ok(names) => names
    Err(e) => return Err(e)
  }
  if names.length() > 128 {
    return Err("probability attribution token limit 128")
  }
  // 先校验整个输入分布，再进行模型计数；不把无关键或空公式当校验豁免。
  for _, value in probabilities {
    if value.is_nan() || value < 0.0 || value > 1.0 {
      return Err("probability outside [0,1]")
    }
  }
  let baseline = match probability(p, probabilities) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  ignore(baseline)
  let result : Array[ProbabilityImpact] = []
  for name in names {
    let observed : Map[String, Bool] = Map([])
    observed[name] = true
    let present = match conditional_probability(p, probabilities, observed) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let missing : Map[String, Bool] = Map([])
    missing[name] = false
    let absent = match conditional_probability(p, probabilities, missing) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    result.push({ token: name, present, absent, delta: present - absent, })
  }
  result.sort_by((a, b) => {
    if a.delta > b.delta {
      return -1
    }
    if a.delta < b.delta {
      return 1
    }
    a.token.lexical_compare(b.token)
  })
  Ok(result)
}
