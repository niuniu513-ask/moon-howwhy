///|
/// 集合成员筛选：保留指定列的值属于 values 的行，注释不变。
///
/// values 为空时得到空关系；重复的候选值不改变结果。匹配仍是精确字符串
/// 相等，不做模式匹配。未知列返回 Err，结果仍遵守关系规模与注释上限。
/// 与 select_equal 的关系是单元素集合的特例；需要 OR 多个等值条件时无需
/// 人为补一个 union_all 的零关系。
pub fn select_in(
  input : Relation,
  column : String,
  values : Array[String],
) -> Result[Relation, String] {
  let input = match relation(input.columns, input.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let index = match input.columns.search(column) {
    Some(i) => i
    None => return Err("unknown column: " + column)
  }
  relation(
    input.columns,
    input.rows.filter(row => values.contains(row.cells[index])),
  )
}

///|
/// 只重命名一列，其余列名、列顺序、行与注释保持不变。
///
/// from 必须存在，to 必须是非空且未被其他列占用的名字。from 等于 to 时
/// 等价于重新校验并复制关系。与整表 rename 相比，调用方在只改一列时无需
/// 手工拼出完整列名数组，也不会意外交换其他列。
pub fn rename_column(
  input : Relation,
  from : String,
  to : String,
) -> Result[Relation, String] {
  let input = match relation(input.columns, input.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let index = match input.columns.search(from) {
    Some(i) => i
    None => return Err("unknown column: " + from)
  }
  if to == "" {
    return Err("empty column name")
  }
  if from == to {
    return Ok(input)
  }
  if input.columns.contains(to) {
    return Err("duplicate column: " + to)
  }
  let columns = input.columns.copy()
  columns[index] = to
  relation(columns, input.rows)
}

///|
/// 指定键的等值连接：left_keys[i] 与 right_keys[i] 逐对相等时配对两行。
///
/// 与 natural_join 相比，两侧键列可以不同名，也不要求所有同名列都相等。
/// 结果保留左表全部列，再追加右表中不是右侧连接键、且不与左表重名的列；
/// 右侧键值等于左侧对应键，因此不重复输出。若右表某个非键输出列与左表
/// 重名，无法无歧义地命名，返回 Err；可先用 rename_column 消歧。
///
/// left_keys 与 right_keys 必须等长；每侧键名不能重复且必须存在。两侧
/// 都传空数组时退化为笛卡尔积。配对成功的两行注释相乘，配对工作量和
/// 输出行保留 65536 / 4096 的硬上限，超限返回 Err，不截断。
pub fn equi_join(
  a : Relation,
  b : Relation,
  left_keys : Array[String],
  right_keys : Array[String],
) -> Result[Relation, String] {
  let a = match relation(a.columns, a.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let b = match relation(b.columns, b.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  if left_keys.length() != right_keys.length() {
    return Err("join key count mismatch")
  }
  if a.rows.length() * b.rows.length() > 65536 {
    return Err("join work limit 65536")
  }
  let left_pos : Array[Int32] = []
  let seen_left : Array[String] = []
  for key in left_keys {
    if seen_left.contains(key) {
      return Err("duplicate left join key: " + key)
    }
    seen_left.push(key)
    match a.columns.search(key) {
      Some(index) => left_pos.push(index)
      None => return Err("unknown left join column: " + key)
    }
  }
  let right_pos : Array[Int32] = []
  let seen_right : Array[String] = []
  for key in right_keys {
    if seen_right.contains(key) {
      return Err("duplicate right join key: " + key)
    }
    seen_right.push(key)
    match b.columns.search(key) {
      Some(index) => right_pos.push(index)
      None => return Err("unknown right join column: " + key)
    }
  }
  let columns = a.columns.copy()
  let extra : Array[Int32] = []
  for j = 0; j < b.columns.length(); j = j + 1 {
    if right_pos.contains(j) {
      continue
    }
    let name = b.columns[j]
    if a.columns.contains(name) {
      return Err("ambiguous output column: " + name)
    }
    columns.push(name)
    extra.push(j)
  }
  let rows : Array[Row] = []
  for x in a.rows {
    for y in b.rows {
      let mut match_keys = true
      for k = 0; k < left_pos.length(); k = k + 1 {
        if x.cells[left_pos[k]] != y.cells[right_pos[k]] {
          match_keys = false
          break
        }
      }
      if match_keys {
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
/// 汇总整张关系：把每一行的来源注释相加成一条「任一输出行成立」的多项式。
///
/// 同一推导若出现在多个输出行会被重复计数，因为每一行都是一次独立的结果
/// 证明；因此系数和影响计数与关系中的 bag 语义一致。返回的多项式可交给
/// best_deletion_plans，一次规划出阻断整张关系全部输出行的删除方案。
/// 空关系汇总为 constant(0)，没有任何推导；常量行会让结果为无条件成立。
pub fn relation_annotation(input : Relation) -> Result[Polynomial, String] {
  let input = match relation(input.columns, input.rows) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let mut total = match constant(0) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  for row in input.rows {
    total = match add(total, row.annotation) {
      Ok(p) => p
      Err(e) => return Err(e)
    }
  }
  Ok(total)
}
