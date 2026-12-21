///|
/// 把任意字符串渲染为安全的 Markdown 行内代码片段。
///
/// 内容先用 JSON 编码，控制字符、引号与反斜线都变成可见转义；围栏长度取
/// 内容中最长连续反引号数加一，所以 token 即使包含 ``` 或换行也不会逃出
/// 行内代码或破坏列表结构。JSON 编码总以双引号开头结尾，不存在首尾空白
/// 被 CommonMark 额外裁掉的问题。
fn markdown_code(text : String) -> String {
  let encoded = @json.to_json(text).stringify()
  let mut longest = 0
  let mut run = 0
  for ch in encoded {
    if ch == '`' {
      run = run + 1
      if run > longest {
        longest = run
      }
    } else {
      run = 0
    }
  }
  let fence = "`".repeat(longest + 1)
  fence + encoded + fence
}

///|
/// 渲染一条来源推导：系数单列，每个因子都是独立的转义代码片段。
fn term_summary(term : Term) -> String {
  if term.factors.is_empty() {
    return term.coefficient.to_string() + "（无条件常数项）"
  }
  let parts : Array[String] = []
  for factor in term.factors {
    parts.push(markdown_code(factor))
  }
  term.coefficient.to_string() + " × " + parts.join(" × ")
}

///|
/// 渲染一组充分来源：因子之间是逻辑 AND；空集合表示无条件来源。
fn witness_summary(factors : Array[String]) -> String {
  if factors.is_empty() {
    return "（空集：无条件成立）"
  }
  let parts : Array[String] = []
  for factor in factors {
    parts.push(markdown_code(factor))
  }
  parts.join(" AND ")
}

///|
/// 把符号部分追加到报告：推导、影响排名、包含最小充分来源与最短解释。
///
/// 只调用公开查询函数，因此报告与 API 语义一致；任何规范化或计数溢出都会
/// 原样向上返回错误，不输出缺项的局部报告。
fn append_symbolic_sections(
  lines : Array[String],
  p : Polynomial,
) -> Result[Unit, String] {
  let ranked = match impacts(p) {
    Ok(list) => list
    Err(e) => return Err(e)
  }
  let minimal = match witnesses(p) {
    Ok(list) => list
    Err(e) => return Err(e)
  }
  let mut multiplicity : Int64 = 0L
  for term in p.terms {
    multiplicity = multiplicity + term.coefficient.to_int64()
  }
  lines.push("- 规范单项式数：" + p.terms.length().to_string())
  lines.push("- bag 重数合计：" + multiplicity.to_string())
  lines.push("- 不同输入记录数：" + ranked.length().to_string())
  lines.push(
    "- 包含最小充分来源集数：" + minimal.length().to_string(),
  )
  lines.push("")
  lines.push("## 推导")
  lines.push("")
  if p.terms.is_empty() {
    lines.push("没有任何推导：这是一个恒假的多项式。")
  } else {
    for i = 0; i < p.terms.length(); i = i + 1 {
      lines.push((i + 1).to_string() + ". " + term_summary(p.terms[i]))
    }
  }
  lines.push("")
  lines.push("## 影响排名")
  lines.push("")
  if ranked.is_empty() {
    lines.push("没有可排名的输入记录。")
  } else {
    for i = 0; i < ranked.length(); i = i + 1 {
      let item = ranked[i]
      lines.push(
        (i + 1).to_string() +
        ". " +
        markdown_code(item.token) +
        "：影响计数 " +
        item.count.to_string(),
      )
    }
  }
  lines.push("")
  lines.push("## 包含最小充分来源集")
  lines.push("")
  if minimal.is_empty() {
    lines.push("没有来源集可以解释结果。")
  } else {
    for i = 0; i < minimal.length(); i = i + 1 {
      lines.push((i + 1).to_string() + ". " + witness_summary(minimal[i]))
    }
  }
  lines.push("")
  lines.push("## 最短解释")
  lines.push("")
  if minimal.is_empty() {
    lines.push("不存在最短解释。")
  } else {
    match smallest_witness(p) {
      Ok(shortest) => lines.push("- " + witness_summary(shortest))
      Err(e) => return Err(e)
    }
  }
  Ok(())
}

///|
/// 生成确定性的中文 Markdown 来源解释报告（不计算事件概率）。
///
/// 报告依次列出概览、规范推导、影响排名、全部包含最小充分来源集和最短
/// 解释。每个 token 以 JSON 转义后的 Markdown 行内代码呈现，能安全显示
/// 引号、竖线、换行或反引号；报告不插入运行时间或随机 id，相同多项式总是
/// 得到逐字节相同的输出。空多项式输出恒假报告，常量项标记为无条件常数项。
/// 规范化或影响计数溢出返回 Err。需要概率与归因时用 audit_markdown。
pub fn explain_markdown(polynomial : Polynomial) -> Result[String, String] {
  let p = match canonical(polynomial.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let lines : Array[String] = ["# 来源解释报告", ""]
  match append_symbolic_sections(lines, p) {
    Ok(_) => ()
    Err(e) => return Err(e)
  }
  lines.push("")
  Ok(lines.join("\n"))
}

///|
/// 生成带精确事件概率与逐记录概率归因的审计报告。
///
/// 先完整验证并计算一次 probability；再调用 probability_impacts 得到每条
/// 记录的 present / absent / delta；最后附上符号解释。token 必须相互独立，
/// 概率在 [0,1]，最多 128 个不同 token。报告中的概率是 Double 的确定性
/// 十进制渲染，不四舍五入成百分数；任何错误都不返回部分报告。
pub fn audit_markdown(
  polynomial : Polynomial,
  probabilities : Map[String, Double],
) -> Result[String, String] {
  let p = match canonical(polynomial.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let event_probability = match probability(p, probabilities) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let attribution = match probability_impacts(p, probabilities) {
    Ok(list) => list
    Err(e) => return Err(e)
  }
  let lines : Array[String] = [
    "# 来源审计报告",
    "",
    "## 事件概率",
    "",
    "- 精确事件概率：" + event_probability.to_string(),
    "- 概率归因记录数：" + attribution.length().to_string(),
    "",
    "## 概率归因",
    "",
  ]
  if attribution.is_empty() {
    lines.push("没有可归因的随机输入记录。")
  } else {
    for i = 0; i < attribution.length(); i = i + 1 {
      let item = attribution[i]
      lines.push(
        (i + 1).to_string() +
        ". " +
        markdown_code(item.token) +
        "：固定为真 " +
        item.present.to_string() +
        "；固定为假 " +
        item.absent.to_string() +
        "；差值 " +
        item.delta.to_string(),
      )
    }
  }
  lines.push("")
  lines.push("## 符号解释")
  lines.push("")
  match append_symbolic_sections(lines, p) {
    Ok(_) => ()
    Err(e) => return Err(e)
  }
  lines.push("")
  Ok(lines.join("\n"))
}

///|
/// 生成预算约束下最便宜删除方案的 Markdown 报告。
///
/// 语义完全由 best_deletion_plans 决定：成本缺省为 1，受保护记录不可删除，
/// 必须删除项计入成本，最多返回 limit 组并按成本、删除数量、字典序排列。
/// 报告额外列出非空保护集合、必须删除集合和显式给出的非默认成本，便于复盘。
/// 约束本身无解时仍返回完整报告并注明没有方案；输入错误或预算耗尽则 Err。
pub fn deletion_plan_markdown(
  polynomial : Polynomial,
  costs : Map[String, Int32],
  guarded_tokens : Array[String],
  required_tokens : Array[String],
  max_cost : Int32,
  limit : Int32,
) -> Result[String, String] {
  let plans = match
    best_deletion_plans(
      polynomial, costs, guarded_tokens, required_tokens, max_cost, limit,
    ) {
    Ok(list) => list
    Err(e) => return Err(e)
  }
  let lines : Array[String] = [
    "# 预算内删除方案",
    "",
    "- 成本上限：" + max_cost.to_string(),
    "- 返回数量上限：" + limit.to_string(),
    "- 可行方案数量：" + plans.length().to_string(),
  ]
  let guarded_parts : Array[String] = []
  for name in guarded_tokens {
    guarded_parts.push(markdown_code(name))
  }
  let guarded_text = if guarded_parts.is_empty() {
    "无"
  } else {
    guarded_parts.join("、")
  }
  lines.push("- 受保护记录：" + guarded_text)
  let required_parts : Array[String] = []
  for name in required_tokens {
    required_parts.push(markdown_code(name))
  }
  let required_text = if required_parts.is_empty() {
    "无"
  } else {
    required_parts.join("、")
  }
  lines.push("- 必须删除记录：" + required_text)
  let overrides : Array[(String, Int32)] = []
  for name, cost in costs {
    overrides.push((name, cost))
  }
  overrides.sort_by((a, b) => a.0.lexical_compare(b.0))
  if overrides.is_empty() {
    lines.push("- 显式成本：无（全部按 1 计）")
  } else {
    let cost_parts : Array[String] = []
    for entry in overrides {
      cost_parts.push(markdown_code(entry.0) + " = " + entry.1.to_string())
    }
    lines.push("- 显式成本：" + cost_parts.join("、"))
  }
  lines.push("")
  lines.push("## 方案")
  lines.push("")
  if plans.is_empty() {
    lines.push("没有满足约束的删除方案。")
  } else {
    for i = 0; i < plans.length(); i = i + 1 {
      let plan = plans[i]
      let parts : Array[String] = []
      for name in plan.removed {
        parts.push(markdown_code(name))
      }
      lines.push(
        (i + 1).to_string() +
        ". 成本 " +
        plan.cost.to_string() +
        "，删除 " +
        plan.removed.length().to_string() +
        " 条：" +
        parts.join("、"),
      )
    }
  }
  lines.push("")
  Ok(lines.join("\n"))
}
