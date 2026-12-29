///|
/// 一条尚可观察的输入记录对根事件的不确定性削减。
///
/// prior 是观察前的独立先验概率；present / absent 分别是在当前证据之外
/// 该记录确定成立或失效时的根事件条件概率；delta = present - absent。
/// expected_variance_reduction 是在当前证据下，用观察结果重算根事件概率时，
/// 其伯努利方差 E[Var(R)] 的期望下降，见 inspection_priorities。
#derive(Eq, ToJson)
pub(all) struct InspectionPriority {
  token : String
  prior : Double
  present : Double
  absent : Double
  delta : Double
  expected_variance_reduction : Double
}

///|
/// 在当前证据下，按「观察哪条记录最能降低结果的不确定性」排序。
///
/// 设 R 为根事件是否成立，当前已知 evidence。先由当前信息得到 q 和
/// q_true=P(R|evidence,t=true)、q_false=P(R|evidence,t=false)。观察 t 后，
/// 以 1-prior 的概率看到假并留下残余方差 q_false(1-q_false)，以 prior
/// 的概率看到真并留下 q_true(1-q_true)。全概率期望与此前 q(1-q) 的非负
/// 差等于 prior*(1-prior)*(q_true-q_false)^2：这是全方差公式中的
/// Var(E[R | evidence, t])。它衡量单次检查预期能消去多少结果方差，
/// 不是熵或互信息，也不含检查成本。
///
/// 只返回证据未固定且先验严格在 (0,1) 内的 token：证据已知的记录无须重查，
/// 先验为 0 或 1 的记录观察后也不会降低方差。token 独立、同名 token 是同一
/// 事件的前提与 probability 相同。返回按 expected_variance_reduction 降序，
/// 再按 token 字典序升序；这是检查收益，不含检查成本。相同成本时直接取首位；
/// 不同成本时可用 expected_variance_reduction / cost 自行比较。
///
/// 所有提供的概率须在 [0,1] 且非 NaN，每条未固定的公式 token 都须有权重；
/// evidence 中的未知 token 返回 Err。最多 128 个公式 token，任一条件计数
/// 超出模型计数预算时整体返回 Err，不返回部分排名或近似值。
pub fn inspection_priorities(
  p : Polynomial,
  probabilities : Map[String, Double],
  evidence : Map[String, Bool],
) -> Result[Array[InspectionPriority], String] {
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
  for _, value in probabilities {
    if value.is_nan() || value < 0.0 || value > 1.0 {
      return Err("probability outside [0,1]")
    }
  }
  for name, _ in evidence {
    if !names.contains(name) {
      return Err("unknown evidence token: " + name)
    }
  }
  let priors : Array[(String, Double)] = []
  for name in names {
    if evidence.contains(name) {
      continue
    }
    let prior = match probabilities.get(name) {
      Some(value) => value
      None => return Err("missing token: " + name)
    }
    priors.push((name, prior))
  }
  let ranked : Array[InspectionPriority] = []
  for pair in priors {
    let (name, prior) = pair
    if prior <= 0.0 || prior >= 1.0 {
      continue
    }
    let observed : Map[String, Bool] = Map([])
    for key, state in evidence {
      observed[key] = state
    }
    observed[name] = true
    let present = match conditional_probability(p, probabilities, observed) {
      Ok(value) => value
      Err(e) => return Err(e)
    }
    observed[name] = false
    let absent = match conditional_probability(p, probabilities, observed) {
      Ok(value) => value
      Err(e) => return Err(e)
    }
    let raw = present - absent
    let delta = if raw < 0.0 { 0.0 } else if raw > 1.0 { 1.0 } else { raw }
    let expected_variance_reduction = prior * (1.0 - prior) * delta * delta
    ranked.push({
      token: name,
      prior,
      present,
      absent,
      delta,
      expected_variance_reduction,
    })
  }
  ranked.sort_by((a, b) => {
    if a.expected_variance_reduction > b.expected_variance_reduction {
      return -1
    }
    if a.expected_variance_reduction < b.expected_variance_reduction {
      return 1
    }
    a.token.lexical_compare(b.token)
  })
  Ok(ranked)
}
