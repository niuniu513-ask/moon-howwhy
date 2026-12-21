///|
/// 报告层的白盒测试：完整渲染、确定性、Markdown 转义和错误透传。
/// 报告只组织公开查询结果，不另算概率或删除方案。

///|
fn rep_sample() -> Polynomial {
  let a = token("a").unwrap()
  let b = token("b").unwrap()
  let c = token("c").unwrap()
  add(multiply(a, b).unwrap(), multiply(a, c).unwrap()).unwrap()
}

///|
/// 检查字符串最长连续反引号，验证报告选用的行内代码围栏足够长。
fn rep_longest_run(text : String) -> Int32 {
  let mut best = 0
  let mut current = 0
  for ch in text {
    if ch == '`' {
      current = current + 1
      if current > best {
        best = current
      }
    } else {
      current = 0
    }
  }
  best
}

///|
/// 完整符号报告：规范化推导、影响排名、全部极小来源及最短解释。
test "explain_markdown renders canonical sections in stable order" {
  // 输入项顺序与因子顺序都不规范，报告应当呈现规范化后的同一结果。
  let messy = polynomial([
    { coefficient: 1, factors: ["c", "a"], },
    { coefficient: 2, factors: ["b", "a"], },
  ]).unwrap()
  let report = explain_markdown(messy).unwrap()
  let expected = [
    "# 来源解释报告", "", "- 规范单项式数：2", "- bag 重数合计：3",
    "- 不同输入记录数：3", "- 包含最小充分来源集数：2", "", "## 推导",
    "", "1. 2 × `\"a\"` × `\"b\"`", "2. 1 × `\"a\"` × `\"c\"`", "", "## 影响排名",
    "", "1. `\"a\"`：影响计数 3", "2. `\"b\"`：影响计数 2", "3. `\"c\"`：影响计数 1",
    "", "## 包含最小充分来源集", "", "1. `\"a\"` AND `\"b\"`", "2. `\"a\"` AND `\"c\"`",
    "", "## 最短解释", "", "- `\"a\"` AND `\"b\"`", "",
  ].join("\n")
  assert_true(report == expected)
  // 独立重建同一规范多项式（系数 2 的 a*b 与系数 1 的 a*c），报告逐字一致。
  let rebuilt = polynomial([
    { coefficient: 1, factors: ["c", "a"], },
    { coefficient: 2, factors: ["a", "b"], },
  ]).unwrap()
  assert_true(report == explain_markdown(rebuilt).unwrap())
}

///|
/// 恒假、无条件常数和单位 token 的不同语义不能混写。
test "explain_markdown distinguishes zero, unconditional constants and atoms" {
  let zero = explain_markdown(constant(0).unwrap()).unwrap()
  assert_true(zero.contains("- 规范单项式数：0"))
  assert_true(zero.contains("- bag 重数合计：0"))
  assert_true(
    zero.contains("没有任何推导：这是一个恒假的多项式。"),
  )
  assert_true(zero.contains("没有来源集可以解释结果。"))
  assert_true(zero.contains("不存在最短解释。"))
  assert_true(!zero.contains("1. "))
  let one = explain_markdown(constant(1).unwrap()).unwrap()
  assert_true(one.contains("1. 1（无条件常数项）"))
  assert_true(one.contains("- bag 重数合计：1"))
  assert_true(one.contains("- 不同输入记录数：0"))
  assert_true(one.contains("- 包含最小充分来源集数：1"))
  assert_true(one.contains("1. （空集：无条件成立）"))
  assert_true(one.contains("- （空集：无条件成立）"))
  let atom = explain_markdown(token("only").unwrap()).unwrap()
  assert_true(atom.contains("1. 1 × `\"only\"`"))
  assert_true(atom.contains("1. `\"only\"`：影响计数 1"))
  assert_true(atom.contains("1. `\"only\"`"))
  assert_true(!atom.contains("无条件"))
}

///|
/// token 中的反引号、换行、标题、竖线和引号只能作为数据出现。
test "explain_markdown fences hostile and unusual token text" {
  let evil = "x```y\n## 注入标题\t\"q\"\\ | ```suffix"
  let p = multiply(token(evil).unwrap(), token("正常").unwrap()).unwrap()
  let report = explain_markdown(p).unwrap()
  let encoded = @json.to_json(evil).stringify()
  let fence = "`".repeat(rep_longest_run(encoded) + 1)
  assert_true(rep_longest_run(encoded) >= 3)
  assert_true(report.contains(fence + encoded + fence))
  assert_true(report.contains("`\"正常\"`"))
  assert_true(!report.contains("\n## 注入标题"))
  // 每条列表记录都是完整一行：恶意文本内的换行必须已编码为可见转义。
  assert_true(!report.contains("× " + evil))
  assert_true(report.contains(encoded))
  // 影响排名和最小来源两处复用同样的安全编码。
  assert_true(
    report.contains("1. " + fence + encoded + fence + "：影响计数 1") ||
    report.contains("2. " + fence + encoded + fence + "：影响计数 1"),
  )
  assert_true(report.contains(fence + encoded + fence + " AND `\"正常\"`"))
}

///|
/// explain_markdown 规范化失败或影响汇总溢出时返回错误，不产出缺节报告。
test "explain_markdown propagates canonicalization and impact errors" {
  let negative : Polynomial = { terms: [{ coefficient: -1, factors: ["a"], }], }
  assert_true(explain_markdown(negative) is Err(_))
  let overflowing = polynomial([
    { coefficient: 1000000000, factors: ["a"], },
    { coefficient: 1, factors: ["a", "b"], },
  ]).unwrap()
  assert_true(explain_markdown(overflowing) is Err(_))
}

///|
/// 审计报告包含精确概率、逐记录归因和符号解释，顺序与 API 排名一致。
test "audit_markdown combines exact probability attribution and explanation" {
  let p = rep_sample()
  let weights : Map[String, Double] = { "a": 0.5, "b": 0.4, "c": 0.6 }
  let report = audit_markdown(p, weights).unwrap()
  let prob = probability(p, weights).unwrap()
  let attr = probability_impacts(p, weights).unwrap()
  assert_true(report.contains("# 来源审计报告"))
  assert_true(report.contains("- 精确事件概率：" + prob.to_string()))
  assert_true(report.contains("- 概率归因记录数：3"))
  // a: 固定真时 b∨c 概率 .76，固定假 0；c: .50-.20=.30；b: .50-.30=.20。
  let lines : Array[String] = []
  for i = 0; i < attr.length(); i = i + 1 {
    let item = attr[i]
    lines.push(
      (i + 1).to_string() +
      ". `\"" +
      item.token +
      "\"`：固定为真 " +
      item.present.to_string() +
      "；固定为假 " +
      item.absent.to_string() +
      "；差值 " +
      item.delta.to_string(),
    )
  }
  for line in lines {
    assert_true(report.contains(line))
  }
  assert_true(
    report.find("1. `\"a\"`").unwrap() < report.find("2. `\"c\"`").unwrap(),
  )
  assert_true(
    report.find("2. `\"c\"`").unwrap() < report.find("3. `\"b\"`").unwrap(),
  )
  assert_true(report.contains("## 符号解释"))
  assert_true(report.contains("1. `\"a\"` AND `\"b\"`"))
  assert_true(report.contains("2. 1 × `\"a\"` × `\"c\"`"))
  assert_true(report == audit_markdown(rep_sample(), weights).unwrap())
  // 归因是条件概率差，不应把 present/absent 混同于仅碰巧相等的边缘概率。
  assert_true(attr[0].delta > attr[1].delta && attr[1].delta > attr[2].delta)
}

///|
/// 审计空公式和无随机输入常量仍给出合法报告，非法权重与超限返回 Err。
test "audit_markdown handles degenerate formulas and rejects invalid distributions" {
  let zero_report = audit_markdown(constant(0).unwrap(), Map([])).unwrap()
  assert_true(zero_report.contains("- 精确事件概率：0"))
  assert_true(zero_report.contains("- 概率归因记录数：0"))
  assert_true(zero_report.contains("没有可归因的随机输入记录。"))
  assert_true(
    zero_report.contains(
      "没有任何推导：这是一个恒假的多项式。",
    ),
  )
  let one_report = audit_markdown(constant(1).unwrap(), Map([])).unwrap()
  assert_true(one_report.contains("- 精确事件概率：1"))
  assert_true(one_report.contains("- 概率归因记录数：0"))
  assert_true(one_report.contains("1. 1（无条件常数项）"))
  let p = rep_sample()
  let valid : Map[String, Double] = { "a": 0.5, "b": 0.4, "c": 0.6 }
  let biased : Map[String, Double] = { "a": 0.5, "b": 0.4, "c": 1.1 }
  assert_true(audit_markdown(p, biased) is Err(_))
  let nan : Map[String, Double] = { "a": 0.5, "b": 0.4, "c": 0.0 / 0.0 }
  assert_true(audit_markdown(p, nan) is Err(_))
  let missing : Map[String, Double] = { "a": 0.5, "b": 0.4 }
  assert_true(audit_markdown(p, missing) is Err(_))
  // 无关键上的非法概率也必须被拒绝，而非因报告没用到它就放过。
  let extra : Map[String, Double] = {
    "a": 0.5,
    "b": 0.4,
    "c": 0.6,
    "ghost": -0.1,
  }
  assert_true(audit_markdown(p, extra) is Err(_))
  // 129 个独立原子超过概率归因上限；probability 本身可以廉价计算它。
  let many_terms : Array[Term] = Array::makei(129, i => {
    coefficient: 1,
    factors: ["k" + i.to_string()],
  })
  let many = polynomial(many_terms).unwrap()
  let all_half : Map[String, Double] = Map([])
  for i = 0; i < 129; i = i + 1 {
    all_half["k" + i.to_string()] = 0.5
  }
  assert_true(probability(many, all_half) is Ok(_))
  assert_true(
    audit_markdown(many, all_half) ==
    Err("probability attribution token limit 128"),
  )
  let negative : Polynomial = { terms: [{ coefficient: -1, factors: ["a"], }], }
  assert_true(audit_markdown(negative, valid) is Err(_))
}

///|
/// 预算报告逐项展示成本、约束、排序后的可行方案；无解是正常报告。
test "deletion_plan_markdown reports weighted plans and constraints" {
  let p = rep_sample()
  let costs : Map[String, Int32] = { "a": 3, "b": 2, "c": 2 }
  let report = deletion_plan_markdown(p, costs, [], [], 4, 8).unwrap()
  assert_true(report.contains("# 预算内删除方案"))
  assert_true(report.contains("- 成本上限：4"))
  assert_true(report.contains("- 返回数量上限：8"))
  assert_true(report.contains("- 可行方案数量：2"))
  assert_true(report.contains("- 受保护记录：无"))
  assert_true(report.contains("- 必须删除记录：无"))
  assert_true(
    report.contains("- 显式成本：`\"a\"` = 3、`\"b\"` = 2、`\"c\"` = 2"),
  )
  assert_true(report.contains("1. 成本 3，删除 1 条：`\"a\"`"))
  assert_true(report.contains("2. 成本 4，删除 2 条：`\"b\"`、`\"c\"`"))
  assert_true(
    report.find("1. 成本 3").unwrap() < report.find("2. 成本 4").unwrap(),
  )
  // limit=1 时报告只列最便宜的一项，与实际求解结果一致。
  let limited = deletion_plan_markdown(p, costs, [], [], 4, 1).unwrap()
  assert_true(limited.contains("- 可行方案数量：1"))
  assert_true(limited.contains("1. 成本 3，删除 1 条：`\"a\"`"))
  assert_true(!limited.contains("2. 成本"))
  // 默认成本完全省略时明确说明，而不伪造显式成本。
  let unit = deletion_plan_markdown(p, Map([]), [], [], 2, 8).unwrap()
  assert_true(unit.contains("- 显式成本：无（全部按 1 计）"))
  // 全部成本为 1 时，删一条 a 比删两条 b、c 更便宜，两者都在预算内。
  assert_true(unit.contains("1. 成本 1，删除 1 条：`\"a\"`"))
  assert_true(unit.contains("2. 成本 2，删除 2 条：`\"b\"`、`\"c\"`"))
}

///|
/// 必删与保护约束进入报告且不改变规划语义；无可行方案仍输出完整章节。
test "deletion_plan_markdown shows guarded, required and empty solutions" {
  let p = rep_sample()
  let costs : Map[String, Int32] = { "a": 2 }
  let b = token("b").unwrap()
  let c = token("c").unwrap()
  let with_guard_clause = add(p, multiply(b, c).unwrap()).unwrap()
  let report = deletion_plan_markdown(
    with_guard_clause,
    costs,
    ["b"],
    ["a"],
    3,
    8,
  ).unwrap()
  assert_true(report.contains("- 受保护记录：`\"b\"`"))
  assert_true(report.contains("- 必须删除记录：`\"a\"`"))
  assert_true(report.contains("- 显式成本：`\"a\"` = 2"))
  assert_true(report.contains("- 可行方案数量：1"))
  // a 是必删的固定成本，剩余 a*c 还需删除非保护的 c，合计 3。
  assert_true(report.contains("1. 成本 3，删除 2 条：`\"a\"`、`\"c\"`"))
  let none = deletion_plan_markdown(
    with_guard_clause,
    costs,
    ["b"],
    ["a"],
    1,
    8,
  ).unwrap()
  assert_true(none.contains("- 可行方案数量：0"))
  assert_true(none.contains("没有满足约束的删除方案。"))
  assert_true(none.contains("- 受保护记录：`\"b\"`"))
  let blocked = deletion_plan_markdown(p, Map([]), ["a", "b", "c"], [], 10, 8).unwrap()
  assert_true(blocked.contains("- 可行方案数量：0"))
  assert_true(
    blocked.contains("- 受保护记录：`\"a\"`、`\"b\"`、`\"c\"`"),
  )
  // 空多项式不需删除即可阻断；返回清单为一项空删除集、成本 0。
  let zero = deletion_plan_markdown(constant(0).unwrap(), Map([]), [], [], 0, 8).unwrap()
  assert_true(zero.contains("- 可行方案数量：1"))
  assert_true(zero.contains("1. 成本 0，删除 0 条："))
}

///|
/// 报告中的约束名同样经过转义；求解器错误原样上抛而不生成误导性报告。
test "deletion_plan_markdown escapes constraints and propagates errors" {
  let nasty = "z```q\n- 伪造条目"
  let p = rep_sample()
  let costs : Map[String, Int32] = { "a": -1 }
  assert_true(
    deletion_plan_markdown(p, costs, [], [], 3, 8) ==
    Err("removal cost for a must be in 1..1000000000"),
  )
  assert_true(
    deletion_plan_markdown(p, Map([]), [], [], -1, 8) ==
    Err("max_cost must be in 0..1000000000"),
  )
  assert_true(
    deletion_plan_markdown(p, Map([]), [], [], 2, 0) ==
    Err("plan limit must be in 1..64"),
  )
  assert_true(
    deletion_plan_markdown(p, Map([]), ["a"], ["a"], 2, 8) ==
    Err("required token is protected: a"),
  )
  // 不存在的受保护名字被保留为约束说明；当前公式中不存在不会伪造命中。
  let unknown_guard = deletion_plan_markdown(p, Map([]), ["unused"], [], 1, 8).unwrap()
  assert_true(unknown_guard.contains("- 受保护记录：`\"unused\"`"))
  assert_true(unknown_guard.contains("- 可行方案数量：1"))
  assert_true(unknown_guard.contains("1. 成本 1，删除 1 条：`\"a\"`"))
  // 零公式带必删项：规划器报告 unknown required；有常数项则无条件阻断失败。
  assert_true(
    deletion_plan_markdown(constant(0).unwrap(), Map([]), [], ["missing"], 5, 8) ==
    Err("unknown required token: missing"),
  )
  assert_true(
    deletion_plan_markdown(constant(1).unwrap(), Map([]), [], [], 5, 8) ==
    Err("unconditional derivation cannot be blocked"),
  )
  // 恶意名字写入显式成本与保护清单时，换行必须留在同一报告行内。
  let costs_evil : Map[String, Int32] = Map([])
  costs_evil[nasty] = 4
  let guarded = deletion_plan_markdown(p, costs_evil, [nasty], [], 1, 8).unwrap()
  let encoded = @json.to_json(nasty).stringify()
  let fence = "`".repeat(rep_longest_run(encoded) + 1)
  assert_true(
    guarded.contains("- 受保护记录：" + fence + encoded + fence),
  )
  assert_true(guarded.contains(fence + encoded + fence + " = 4"))
  assert_true(!guarded.contains("\n- 伪造条目"))
}
