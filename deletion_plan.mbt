///|
/// 一组阻断全部推导的删除方案及其加权成本。
///
/// removed 是实际需要删除的 token（含必须删除项），按字典序排列。
/// cost 是删除这些 token 的总成本：必须删除项的固定成本加可选删除项成本。
#derive(Eq, ToJson)
pub(all) struct DeletionPlan {
  removed : Array[String]
  cost : Int32
}

///|
/// 带约束和权重的删除搜索状态。
///
/// supports 已去掉被必须删除项覆盖的推导；每个剩余支持按 token 字典序排列。
/// picked 区分已选 token 与单纯被分支排除的 token，excluded 只禁止本轮后续选择。
priv struct PlanSearch {
  supports : Array[Array[String]]
  costs : Map[String, Int32]
  guarded : Map[String, Bool]
  excluded : Map[String, Bool]
  picked : Map[String, Bool]
  required : Array[String]
  chosen : Array[String]
  max_cost : Int32
  limit : Int32
  answers : Array[DeletionPlan]
  mut work : Int32
}

///|
/// 有约束的最小成本删除方案：在预算内返回至多 limit 组最便宜且可选部分包含极小的阻断方案。
///
/// 输入是一条结果的来源多项式。删除一组 token 后若不存在任何完全不含它们
/// 的推导，则该组 token 阻断结果。与 minimal_deletions 枚举所有包含最小方案
/// 不同，本函数解决加权命中集问题：
/// - costs 给 token 指定 1..1000000000 的正整数成本；未列出的 token 成本为 1。
///   成本为 0 或负数会被拒绝，避免零成本循环与无意义分支。
/// - protected_tokens 是不可删除的记录；若某条剩余推导只能靠这些记录阻断，
///   则该预算内没有可行方案。
/// - required_tokens 是已经确定必须删除的记录。它们必须出现在多项式中，
///   且不能同时受保护；成本计入总成本。包含其中任一项的推导直接视为已阻断。
///   除这些固定必删项外，返回的每个可选删除项都必须是必要的；冗余超集不占名额。
/// - max_cost 是总成本上限，取 0..1000000000。
/// - limit 取 1..64，只保留按（成本升序、删除数量升序、字典序升序）排列的前列。
///
/// 零多项式本来就不存在结果：返回一组仅含 required_tokens 的方案。每个单项式
/// 都会重新规范化；空因子的无条件推导无法靠删除记录阻断，返回 Err。输入矛盾
/// 或越界返回 Err；约束本身导致无解时返回 Ok([])，超限不会返回部分结果。
/// 每次搜索最多计 5,000,000 个工作单位，超限返回固定错误。
pub fn best_deletion_plans(
  polynomial : Polynomial,
  costs : Map[String, Int32],
  protected_tokens : Array[String],
  required_tokens : Array[String],
  max_cost : Int32,
  limit : Int32,
) -> Result[Array[DeletionPlan], String] {
  if max_cost < 0 || max_cost > 1000000000 {
    return Err("max_cost must be in 0..1000000000")
  }
  if limit < 1 || limit > 64 {
    return Err("plan limit must be in 1..64")
  }
  for name, cost in costs {
    if cost < 1 || cost > 1000000000 {
      return Err("removal cost for " + name + " must be in 1..1000000000")
    }
  }
  let p = match canonical(polynomial.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let required : Array[String] = []
  for name in required_tokens {
    if protected_tokens.contains(name) {
      return Err("required token is protected: " + name)
    }
    if !required.contains(name) {
      required.push(name)
    }
  }
  required.sort_by((a, b) => a.lexical_compare(b))
  let present : Map[String, Bool] = Map([])
  for term in p.terms {
    for factor in term.factors {
      present[factor] = true
    }
  }
  for name in required {
    if !present.contains(name) {
      return Err("unknown required token: " + name)
    }
  }
  let required_set : Map[String, Bool] = Map([])
  for name in required {
    required_set[name] = true
  }
  let supports : Array[Array[String]] = []
  for term in p.terms {
    if term.factors.is_empty() {
      return Err("unconditional derivation cannot be blocked")
    }
    let mut blocked = false
    for factor in term.factors {
      if required_set.contains(factor) {
        blocked = true
        break
      }
    }
    if blocked {
      continue
    }
    let support : Array[String] = []
    for factor in term.factors {
      if support.is_empty() || support[support.length() - 1] != factor {
        support.push(factor)
      }
    }
    if !supports.contains(support) {
      supports.push(support)
    }
  }
  supports.sort_by((a, b) => {
    let by_size = a.length().compare(b.length())
    if by_size == 0 {
      compare_factors(a, b)
    } else {
      by_size
    }
  })
  let mut base : Int64 = 0L
  for name in required {
    base = base + plan_token_cost(costs, name).to_int64()
  }
  if base > max_cost.to_int64() {
    return Ok([])
  }
  let guarded : Map[String, Bool] = Map([])
  for name in protected_tokens {
    guarded[name] = true
  }
  let search : PlanSearch = {
    supports,
    costs,
    guarded,
    excluded: Map([]),
    picked: Map([]),
    required,
    chosen: [],
    max_cost,
    limit,
    answers: [],
    work: 0,
  }
  match search_plans(search, base.to_int()) {
    Err(e) => Err(e)
    Ok(_) => {
      search.answers.sort_by((a, b) => compare_plans(a, b))
      Ok(search.answers)
    }
  }
}

///|
/// 读取单个 token 的删除成本；缺省为 1。
fn plan_token_cost(costs : Map[String, Int32], name : String) -> Int32 {
  match costs.get(name) {
    Some(value) => value
    None => 1
  }
}

///|
/// 检查当前叶节点的可选删除项是否都不可省略，并按扫描量计入工作预算。
///
/// 必须删除项是调用方固定要求，不参与可省略判定。对每个被选中的可选 token，
/// 必须存在一条剩余推导，它在该推导的全部已选 token 中是唯一命中者；否则去掉
/// 该 token 仍覆盖所有推导，正成本意味着它一定比其真子集更贵，不应作为方案返回。
fn plan_is_minimal(search : PlanSearch) -> Result[Bool, String] {
  for factor in search.chosen {
    let mut private_support = false
    for support in search.supports {
      search.work = search.work + support.length() + 1
      if search.work > 5000000 {
        return Err("deletion plan work limit 5000000")
      }
      let mut contains_factor = false
      let mut hits = 0
      for name in support {
        if search.picked.contains(name) {
          hits = hits + 1
          if name == factor {
            contains_factor = true
          }
        }
      }
      if contains_factor && hits == 1 {
        private_support = true
        break
      }
    }
    if !private_support {
      return Ok(false)
    }
  }
  Ok(true)
}

///|
/// 加权方案的确定性顺序：先比总成本，再比删除数量，最后比 token 字典序。
fn compare_plans(a : DeletionPlan, b : DeletionPlan) -> Int32 {
  let by_cost = a.cost.compare(b.cost)
  if by_cost != 0 {
    return by_cost
  }
  let by_size = a.removed.length().compare(b.removed.length())
  if by_size != 0 {
    return by_size
  }
  compare_factors(a.removed, b.removed)
}

///|
/// 把候选方案加入至多 limit 组的前列，或替换当前最差的一组。
///
/// 相同 token 集合理论上不会重复到达；即便成本表或排序导致同分，也以完整
/// 方案顺序决定去留。替换不会增加 answers 的长度。
fn offer_plan(search : PlanSearch, cost : Int32) -> Unit {
  let removed = search.required.copy()
  for name in search.chosen {
    removed.push(name)
  }
  removed.sort_by((a, b) => a.lexical_compare(b))
  let candidate : DeletionPlan = { removed, cost, }
  if search.answers.length() < search.limit {
    search.answers.push(candidate)
    return
  }
  let mut worst = 0
  for i = 1; i < search.answers.length(); i = i + 1 {
    if compare_plans(search.answers[worst], search.answers[i]) < 0 {
      worst = i
    }
  }
  if compare_plans(candidate, search.answers[worst]) < 0 {
    search.answers[worst] = candidate
  }
}

///|
/// 当前已经保存 limit 组方案时，返回其中最大的成本；未满时返回 None。
///
/// 成本全为正，所以当前部分成本已经达到该值且还有未覆盖推导时，任何延伸
/// 都必然更差，可以安全剪枝。
fn plan_cutoff(search : PlanSearch) -> Int32? {
  if search.answers.length() < search.limit {
    return None
  }
  let mut worst = search.answers[0].cost
  for i = 1; i < search.answers.length(); i = i + 1 {
    if search.answers[i].cost > worst {
      worst = search.answers[i].cost
    }
  }
  Some(worst)
}

///|
/// 加权命中集的分支定界搜索。
///
/// 每次挑当前未覆盖推导中可选 token 最少的一条，并按（成本、token）排序
/// 依次尝试。尝试第 i 个候选时排除同支持中的前 i-1 个候选，使每个命中集
/// 只沿一条路径到达。所有成本为正，因此当前成本超过预算或已保存方案的成本
/// 上限时可以停止延伸。工作预算只计确定性扫描单位，耗尽时整个调用报错。
fn search_plans(
  search : PlanSearch,
  current_cost : Int32,
) -> Result[Unit, String] {
  search.work = search.work + 1
  if search.work > 5000000 {
    return Err("deletion plan work limit 5000000")
  }
  let cutoff = plan_cutoff(search)
  match cutoff {
    Some(worst) => if current_cost > worst { return Ok(()) }
    None => ()
  }
  let mut next : Array[String]? = None
  let mut fewest = 4097
  for support in search.supports {
    search.work = search.work + support.length() + 1
    if search.work > 5000000 {
      return Err("deletion plan work limit 5000000")
    }
    let mut covered = false
    for factor in support {
      if search.picked.contains(factor) {
        covered = true
        break
      }
    }
    if covered {
      continue
    }
    let available : Array[String] = []
    for factor in support {
      if !search.guarded.contains(factor) && !search.excluded.contains(factor) {
        available.push(factor)
      }
    }
    if available.is_empty() {
      return Ok(())
    }
    if available.length() < fewest {
      fewest = available.length()
      next = Some(available)
    }
  }
  match next {
    None => {
      let minimal = match plan_is_minimal(search) {
        Ok(value) => value
        Err(e) => return Err(e)
      }
      if minimal {
        offer_plan(search, current_cost)
      }
      Ok(())
    }
    Some(candidates) => {
      candidates.sort_by((a, b) => {
        let ca = plan_token_cost(search.costs, a)
        let cb = plan_token_cost(search.costs, b)
        if ca != cb {
          ca.compare(cb)
        } else {
          a.lexical_compare(b)
        }
      })
      match cutoff {
        Some(worst) => if current_cost >= worst { return Ok(()) }
        None => ()
      }
      for factor in candidates {
        let added = plan_token_cost(search.costs, factor)
        let total = current_cost.to_int64() + added.to_int64()
        if total <= search.max_cost.to_int64() {
          let next_cost = total.to_int()
          search.picked[factor] = true
          search.chosen.push(factor)
          match search_plans(search, next_cost) {
            Ok(_) => ()
            Err(e) => {
              ignore(search.chosen.pop())
              search.picked.remove(factor)
              return Err(e)
            }
          }
          ignore(search.chosen.pop())
          search.picked.remove(factor)
        }
        search.excluded[factor] = true
      }
      for factor in candidates {
        search.excluded.remove(factor)
      }
      Ok(())
    }
  }
}
