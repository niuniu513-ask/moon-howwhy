///|
/// 预算内删除规划器的白盒测试：加权取舍、保护/必删约束、确定性截断、
/// 资源上限，以及与小规模穷举基准的逐项一致性。
///
/// 测试只通过公开数据构造输入。穷举器独立枚举 token 子集并验证阻断条件，
/// 不复用实现中的分支定界或排序辅助函数。
fn dp_small_formula() -> Polynomial {
  polynomial([
    { coefficient: 3, factors: ["a", "b"], },
    { coefficient: 1, factors: ["a", "c"], },
    { coefficient: 2, factors: ["d", "e"], },
    { coefficient: 1, factors: ["b", "d"], },
    { coefficient: 4, factors: ["f"], },
  ]).unwrap()
}

///|
/// 穷举基准的一条候选方案：对应固定小公式全部 token 的一个子集。
struct DpReferencePlan {
  removed : Array[String]
  cost : Int32
}

///|
/// 判定一个 token 子集是否包含全部必删项且阻断每条推导。
fn dp_reference_feasible(
  p : Polynomial,
  selected : Map[String, Bool],
  required : Array[String],
) -> Bool {
  for name in required {
    if !selected.contains(name) {
      return false
    }
  }
  for term in p.terms {
    let mut blocked = false
    for factor in term.factors {
      if selected.contains(factor) {
        blocked = true
        break
      }
    }
    if !blocked {
      return false
    }
  }
  true
}

///|
/// 独立于实现的穷举基准：枚举全部子集，保留包含极小的命中集，再按公开契约排序。
fn dp_reference_plans(
  p : Polynomial,
  costs : Map[String, Int32],
  protected_tokens : Array[String],
  required_tokens : Array[String],
  max_cost : Int32,
  limit : Int32,
) -> Array[DeletionPlan] {
  let names = tokens(p).unwrap()
  let feasible_masks : Array[Int32] = []
  let masks_total = 1 << names.length()
  for mask = 0; mask < masks_total; mask = mask + 1 {
    let selected : Map[String, Bool] = Map([])
    let mut cost : Int32 = 0
    let mut allowed = true
    for i = 0; i < names.length(); i = i + 1 {
      if (mask & (1 << i)) != 0 {
        let name = names[i]
        if protected_tokens.contains(name) {
          allowed = false
          break
        }
        selected[name] = true
        cost = cost + costs.get(name).unwrap_or_else(() => 1)
      }
    }
    if allowed &&
      cost <= max_cost &&
      dp_reference_feasible(p, selected, required_tokens) {
      feasible_masks.push(mask)
    }
  }
  let plans : Array[DpReferencePlan] = []
  for mask in feasible_masks {
    let mut subset_also_works = false
    for other in feasible_masks {
      if other != mask && (other & mask) == other {
        subset_also_works = true
        break
      }
    }
    if subset_also_works {
      continue
    }
    let removed : Array[String] = []
    let mut cost : Int32 = 0
    for i = 0; i < names.length(); i = i + 1 {
      if (mask & (1 << i)) != 0 {
        removed.push(names[i])
        cost = cost + costs.get(names[i]).unwrap_or_else(() => 1)
      }
    }
    plans.push({ removed, cost, })
  }
  plans.sort_by((left, right) => {
    if left.cost != right.cost {
      left.cost.compare(right.cost)
    } else if left.removed.length() != right.removed.length() {
      left.removed.length().compare(right.removed.length())
    } else {
      compare_factors(left.removed, right.removed)
    }
  })
  let result : Array[DeletionPlan] = []
  for plan in plans {
    if result.length() < limit {
      result.push({ removed: plan.removed, cost: plan.cost, })
    }
  }
  result
}

///|
/// 共享一条记录的两条路径：单位成本下直接删共享记录更便宜；显式成本可反转结论。
test "weighted plans trade shared records against alternative cuts" {
  let p = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["b", "c"], },
  ]).unwrap()
  assert_true(
    best_deletion_plans(p, Map([]), [], [], 3, 8).unwrap() ==
    [{ removed: ["b"], cost: 1, }, { removed: ["a", "c"], cost: 2, }],
  )
  let weighted = best_deletion_plans(p, { "b": 4 }, [], [], 6, 8).unwrap()
  // 两组仍都在预算内：先返回更便宜的替代切，再返回较贵的共享记录。
  assert_true(
    weighted ==
    [{ removed: ["a", "c"], cost: 2, }, { removed: ["b"], cost: 4, }],
  )
  assert_true(
    best_deletion_plans(p, { "b": 4 }, [], [], 6, 1).unwrap() ==
    [{ removed: ["a", "c"], cost: 2, }],
  )
  // 显式成本可以反转：贵的共享记录不再是最优选择。
  let reversed = best_deletion_plans(p, { "a": 4, "c": 4 }, [], [], 8, 8).unwrap()
  assert_true(reversed[0] == { removed: ["b"], cost: 1, })
}

///|
/// 同成本先比删除数量，再按字典序；limit 恰好保留最小的若干组。
test "plans break equal-cost ties by size and lexical order" {
  // 两条推导 a*b 与 a*c 的极小命中集：删共享记录成本 2，或删两条各成本 1。
  let p = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["a", "c"], },
  ]).unwrap()
  assert_true(
    best_deletion_plans(p, { "a": 2 }, [], [], 2, 8).unwrap() ==
    [{ removed: ["a"], cost: 2, }, { removed: ["b", "c"], cost: 2, }],
  )
  assert_true(
    best_deletion_plans(p, { "a": 2 }, [], [], 2, 1).unwrap() ==
    [{ removed: ["a"], cost: 2, }],
  )
  let lexical = best_deletion_plans(
    // 单条推导 a*b*c：删其中任意一条即可，同成本按字典序取前两组。
    polynomial([{ coefficient: 1, factors: ["c", "a", "b"], }]).unwrap(),
    Map([]),
    [],
    [],
    1,
    2,
  ).unwrap()
  assert_true(
    lexical == [{ removed: ["a"], cost: 1, }, { removed: ["b"], cost: 1, }],
  )
}

///|
/// 已确定的必删项计入预算并覆盖相关推导；其余推导仍需阻断。
test "required deletions are charged once and prune covered derivations" {
  let p = polynomial([
    { coefficient: 100, factors: ["a", "b"], },
    { coefficient: 1, factors: ["a", "c"], },
    { coefficient: 1, factors: ["d", "e"], },
  ]).unwrap()
  let plans = best_deletion_plans(p, { "a": 2, "d": 3 }, [], ["a", "a"], 5, 8).unwrap()
  assert_true(plans.length() == 2)
  // 剩余 d*e 可以删 d（3）或更便宜的 e（默认成本 1），两组都是包含极小方案。
  assert_true(
    plans ==
    [{ removed: ["a", "e"], cost: 3, }, { removed: ["a", "d"], cost: 5, }],
  )
  assert_true(
    best_deletion_plans(p, { "a": 2 }, [], ["a"], 1, 8).unwrap() == [],
  )
  let zero = constant(0).unwrap()
  assert_true(
    best_deletion_plans(zero, Map([]), [], [], 0, 8).unwrap() ==
    [{ removed: [], cost: 0, }],
  )
  assert_true(
    best_deletion_plans(zero, { "a": 2 }, [], ["a", "a"], 2, 8) ==
    Err("unknown required token: a"),
  )
  assert_true(
    best_deletion_plans(zero, { "a": 3 }, [], ["a"], 2, 8) ==
    Err("unknown required token: a"),
  )
}

///|
/// 保护记录不可购买；若每条剩余推导都被不可删除记录挡住则无可行方案。
test "protected records force alternatives or make the budget infeasible" {
  let p = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["b", "c"], },
  ]).unwrap()
  assert_true(
    best_deletion_plans(p, { "a": 4 }, ["b"], [], 3, 8).unwrap() == [],
  )
  assert_true(
    best_deletion_plans(p, { "a": 4, "c": 3 }, ["b"], [], 7, 8).unwrap() ==
    [{ removed: ["a", "c"], cost: 7, }],
  )
  let single = polynomial([{ coefficient: 1, factors: ["a", "b"], }]).unwrap()
  assert_true(
    best_deletion_plans(single, { "a": 2 }, ["b"], [], 1, 8).unwrap() == [],
  )
  assert_true(
    best_deletion_plans(single, { "a": 2 }, ["b"], [], 2, 8).unwrap() ==
    [{ removed: ["a"], cost: 2, }],
  )
  // 保护的未知名字不妨碍求解；它不会凭空出现在方案里。
  assert_true(
    best_deletion_plans(single, Map([]), ["unused"], [], 1, 8).unwrap() ==
    [{ removed: ["a"], cost: 1, }, { removed: ["b"], cost: 1, }],
  )
}

///|
/// 矛盾输入和越界参数返回稳定错误，不能悄悄返回空方案。
test "planner validates coefficients, budgets, limits and constraints" {
  let p = token("a").unwrap()
  assert_true(
    best_deletion_plans(p, Map([]), [], [], -1, 8) ==
    Err("max_cost must be in 0..1000000000"),
  )
  assert_true(
    best_deletion_plans(p, Map([]), [], [], 1000000001, 8) ==
    Err("max_cost must be in 0..1000000000"),
  )
  assert_true(
    best_deletion_plans(p, Map([]), [], [], 1, 0) ==
    Err("plan limit must be in 1..64"),
  )
  assert_true(
    best_deletion_plans(p, Map([]), [], [], 1, 65) ==
    Err("plan limit must be in 1..64"),
  )
  for bad in [0, -3, 1000000001] {
    assert_true(
      best_deletion_plans(p, { "a": bad }, [], [], 10, 8) ==
      Err("removal cost for a must be in 1..1000000000"),
    )
  }
  assert_true(
    best_deletion_plans(p, Map([]), ["a"], ["a"], 1, 8) ==
    Err("required token is protected: a"),
  )
  assert_true(
    best_deletion_plans(p, Map([]), [], ["missing"], 1, 8) ==
    Err("unknown required token: missing"),
  )
  let unconditional = add(constant(1).unwrap(), p).unwrap()
  assert_true(
    best_deletion_plans(unconditional, Map([]), [], [], 5, 8) ==
    Err("unconditional derivation cannot be blocked"),
  )
  let negative : Polynomial = { terms: [{ coefficient: -1, factors: ["a"], }], }
  assert_true(best_deletion_plans(negative, Map([]), [], [], 5, 8) is Err(_))
}

///|
/// 成本为正时必删项最多 1e9，预算同为 1e9；不得用中间 Int32 回绕。
test "planner handles billion-scale costs without signed overflow" {
  let p = polynomial([
    { coefficient: 1, factors: ["a", "b"], },
    { coefficient: 1, factors: ["a", "c"], },
  ]).unwrap()
  let costs : Map[String, Int32] = { "a": 1000000000, "b": 999999999 }
  assert_true(
    best_deletion_plans(p, costs, [], [], 1000000000, 8).unwrap() ==
    [
      { removed: ["a"], cost: 1000000000, },
      { removed: ["b", "c"], cost: 1000000000, },
    ],
  )
  assert_true(
    best_deletion_plans(p, costs, [], [], 999999998, 8).unwrap() == [],
  )
  assert_true(
    best_deletion_plans(p, costs, [], ["b"], 1000000000, 8).unwrap() ==
    [{ removed: ["b", "c"], cost: 1000000000, }],
  )
}

///|
/// 与独立子集穷举比较：无额外约束、必删+保护、低预算与 limit 截断。
test "planner matches exhaustive minimal hitting sets on a shared formula" {
  let p = dp_small_formula()
  let costs : Map[String, Int32] = { "a": 3, "c": 2, "e": 4, "f": 2 }
  let cases : Array[(Array[String], Array[String], Int32, Int32)] = [
    ([], [], 9, 64),
    ([], ["b"], 9, 64),
    (["c"], [], 8, 3),
    (["c", "f"], ["b"], 7, 4),
    ([], [], 2, 8),
    ([], [], 0, 8),
  ]
  for entry in cases {
    let protected_tokens = entry.0
    let required_tokens = entry.1
    let max_cost = entry.2
    let limit = entry.3
    let expected = dp_reference_plans(
      p, costs, protected_tokens, required_tokens, max_cost, limit,
    )
    let got = best_deletion_plans(
      p, costs, protected_tokens, required_tokens, max_cost, limit,
    ).unwrap()
    assert_true(got == expected)
    for plan in got {
      let removed_set : Map[String, Bool] = Map([])
      for name in plan.removed {
        removed_set[name] = true
      }
      assert_true(dp_reference_feasible(p, removed_set, required_tokens))
    }
  }
}

///|
/// 多组独立二选一需要走遍大量分支；达到工作预算时整次报错而非只给部分最优解。
test "planner reports exhausted work budget without truncating answers" {
  let pairs = (count : Int32) => {
    polynomial(
      Array::makei(count, i => { coefficient: 1, factors: ["a\{i}", "b\{i}"], }),
    ).unwrap()
  }
  let many = best_deletion_plans(pairs(20), Map([]), [], [], 20, 64)
  assert_true(many == Err("deletion plan work limit 5000000"))
  let moderate = best_deletion_plans(pairs(5), Map([]), [], [], 5, 64).unwrap()
  // 32 个最小命中集，每个成本均为 5，按字典序排列。
  assert_true(moderate.length() == 32)
  for plan in moderate {
    assert_true(plan.cost == 5 && plan.removed.length() == 5)
  }
  assert_true(moderate[0].removed == ["a0", "a1", "a2", "a3", "a4"])
  assert_true(moderate[31].removed == ["b0", "b1", "b2", "b3", "b4"])
}
