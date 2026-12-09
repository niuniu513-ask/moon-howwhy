///|
/// 关系中的一行：位置化的字符串单元格，加上一条来源注释。
///
/// 单元格按列顺序存放，相等性用精确字符串相等（不做大小写或 Unicode 归一）。
/// annotation 为 constant(0) 的行没有推导，构造关系时会被丢弃。
#derive(Eq, ToJson)
pub(all) struct Row {
  cells : Array[String]
  annotation : Polynomial
}

///|
/// 采用 bag 语义的关系：列名唯一，相等元组按多项式相加合并。
///
/// 行按单元格字典序排序，因此同样的输入总是得到同样的输出顺序。
/// 上限为 64 列、4096 行；每次公开操作都会重新校验并复制数组，
/// 调用方之后修改传入数组不会影响已构造的关系。
#derive(Eq, ToJson)
pub(all) struct Relation {
  columns : Array[String]
  rows : Array[Row]
}

///|
/// 关系构造入口：校验列名、行宽与注释，合并同值元组并排序。
///
/// 列名不能为空或重复，行宽必须与列数一致，注释超限会向上返回 Err。
/// 注释为常量 0 的行被丢弃；同值行的注释相加，因此重复插入同一行
/// 会得到系数 2，而不是两条独立记录。
pub fn relation(
  columns : Array[String],
  rows : Array[Row],
) -> Result[Relation, String] {
  if columns.length() > 64 || rows.length() > 4096 {
    return Err("relation limit: 64 columns / 4096 rows")
  }
  let seen : Array[String] = []
  for c in columns {
    if c == "" || seen.contains(c) {
      return Err("empty or duplicate column")
    }
    seen.push(c)
  }
  let result : Array[Row] = []
  for row in rows {
    if row.cells.length() != columns.length() {
      return Err("row width mismatch")
    }
    let p = match polynomial(row.annotation.terms) {
      Ok(p) => p
      Err(e) => return Err(e)
    }
    if p.terms.is_empty() {
      continue
    }
    let mut found = false
    for i = 0; i < result.length(); i = i + 1 {
      if result[i].cells == row.cells {
        let annotation = match add(result[i].annotation, p) {
          Ok(p) => p
          Err(e) => return Err(e)
        }
        result[i] = { cells: row.cells.copy(), annotation, }
        found = true
        break
      }
    }
    if !found {
      result.push({ cells: row.cells.copy(), annotation: p, })
    }
  }
  result.sort_by((a, b) => compare_factors(a.cells, b.cells))
  Ok({ columns: columns.copy(), rows: result, })
}

///|
/// 源表构造：为每一行指定一个全局唯一的 token，注释为单 token 多项式。
///
/// token 必须与行数一一对应且互不重复，否则返回 Err：不同来源的不同记录
/// 必须使用不同的 token，有意复用 token 才表示共享来源或自连接。
/// 重复 token 会让两行被误认为同一输入事件。
pub fn source(
  columns : Array[String],
  cells : Array[Array[String]],
  tokens : Array[String],
) -> Result[Relation, String] {
  if columns.length() > 64 || cells.length() > 4096 {
    return Err("source limit: 64 columns / 4096 rows")
  }
  if cells.length() != tokens.length() {
    return Err("token count mismatch")
  }
  let seen : Array[String] = []
  let rows : Array[Row] = []
  for i = 0; i < cells.length(); i = i + 1 {
    if seen.contains(tokens[i]) {
      return Err("duplicate source token")
    }
    seen.push(tokens[i])
    let annotation = match token(tokens[i]) {
      Ok(p) => p
      Err(e) => return Err(e)
    }
    rows.push({ cells: cells[i], annotation, })
  }
  relation(columns, rows)
}

///|
/// 选择：保留指定列等于给定值的行，注释不变。
///
/// 值匹配是精确字符串相等，不支持通配或范围；列不存在时返回 Err。
pub fn select_equal(
  input : Relation,
  column : String,
  value : String,
) -> Result[Relation, String] {
  let input = match relation(input.columns, input.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let index = match input.columns.search(column) {
    Some(i) => i
    None => return Err("unknown column: " + column)
  }
  relation(input.columns, input.rows.filter(row => row.cells[index] == value))
}

///|
/// 投影：按给定列顺序保留单元格，注释不变。不做 SQL DISTINCT。
///
/// 投影后相等的元组仍按多项式相加合并，所以 bag 重数与替代推导都被保留。
/// 重复列或未知列返回 Err；空列数组是合法的，得到零列关系。
pub fn project(
  input : Relation,
  columns : Array[String],
) -> Result[Relation, String] {
  let input = match relation(input.columns, input.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let indices : Array[Int32] = []
  for c in columns {
    match input.columns.search(c) {
      Some(i) => indices.push(i)
      None => return Err("unknown column: " + c)
    }
  }
  let rows = input.rows.map(row => {
    cells: indices.map(i => row.cells[i]),
    annotation: row.annotation,
  })
  relation(columns, rows)
}

///|
/// 并集（bag 语义）：列名与顺序必须完全一致，同值元组的注释相加。
///
/// 与 SQL UNION ALL 一致，不自动去重；重数体现在注释系数里。
pub fn union_all(a : Relation, b : Relation) -> Result[Relation, String] {
  if a.columns != b.columns {
    return Err("union schemas differ")
  }
  let rows = a.rows.copy()
  for row in b.rows {
    rows.push(row)
  }
  relation(a.columns, rows)
}

///|
/// 自然连接：按同名列相等配对，注释相乘；无公共列时退化为笛卡尔积。
///
/// 连接结果的行数上限为 4096、输入行对数上限为 65536，超限返回 Err
/// 而不是截断。列顺序为左表列加右表非公共列。
pub fn natural_join(a : Relation, b : Relation) -> Result[Relation, String] {
  let a = match relation(a.columns, a.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let b = match relation(b.columns, b.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  if a.rows.length() * b.rows.length() > 65536 {
    return Err("join work limit 65536")
  }
  let columns = a.columns.copy()
  let common : Array[(Int32, Int32)] = []
  let extra : Array[Int32] = []
  for j = 0; j < b.columns.length(); j = j + 1 {
    match a.columns.search(b.columns[j]) {
      Some(i) => common.push((i, j))
      None => {
        columns.push(b.columns[j])
        extra.push(j)
      }
    }
  }
  let rows : Array[Row] = []
  for x in a.rows {
    for y in b.rows {
      if common.all(pair => x.cells[pair.0] == y.cells[pair.1]) {
        let annotation = match multiply(x.annotation, y.annotation) {
          Ok(p) => p
          Err(e) => return Err(e)
        }
        let cells = x.cells.copy()
        for j in extra {
          cells.push(y.cells[j])
        }
        rows.push({ cells, annotation, })
        if rows.length() > 4096 {
          return Err("join output row limit 4096")
        }
      }
    }
  }
  relation(columns, rows)
}

///|
/// 重命名全部列，用于自连接前的列名消歧或对齐 schema。
///
/// 新列名个数必须与列数相同，且不能为空或重复，否则返回 Err。
pub fn rename(
  input : Relation,
  columns : Array[String],
) -> Result[Relation, String] {
  let input = match relation(input.columns, input.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  if columns.length() != input.columns.length() {
    return Err("rename width mismatch")
  }
  relation(columns, input.rows)
}

///|
/// What-if 删除：移除所有使用给定 token 的推导，再按结果重建关系。
///
/// 采用布尔支持语义：一条推导只要用到被删 token 之一就整体失效；系数（bag
/// 重数）在保留下来的推导里保持不变。删除后没有推导的行被丢弃。
/// 这是「同一查询用删除后的输入重算」的精确等价物，不需要重新执行连接。
pub fn delete_tokens(
  input : Relation,
  removed : Array[String],
) -> Result[Relation, String] {
  let input = match relation(input.columns, input.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let rows : Array[Row] = []
  for row in input.rows {
    let terms = row.annotation.terms.filter(t => {
      !t.factors.any(f => removed.contains(f))
    })
    rows.push({ cells: row.cells, annotation: { terms, }, })
  }
  relation(input.columns, rows)
}

///|
/// 整个关系上按 token 汇总的影响计数，按计数降序、token 字典序升序。
///
/// 每一行取 impacts 后逐 token 相加，回答「整张输出表里哪条输入记录最值得
/// 先查」。计数是各行的推导条数之和，因此同一记录在多个结果行出现时会累计。
/// 累计值超过 10^9 时返回 Err。
pub fn relation_impacts(input : Relation) -> Result[Array[Impact], String] {
  let input = match relation(input.columns, input.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let totals : Map[String, Int32] = Map([])
  for row in input.rows {
    let row_impacts = match impacts(row.annotation) {
      Ok(list) => list
      Err(e) => return Err(e)
    }
    for pair in row_impacts {
      let current = match totals.get(pair.token) {
        Some(v) => v
        None => 0
      }
      if current > 1000000000 - pair.count {
        return Err("relation influence overflow 1000000000")
      }
      totals[pair.token] = current + pair.count
    }
  }
  let result : Array[Impact] = []
  for name, count in totals {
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
