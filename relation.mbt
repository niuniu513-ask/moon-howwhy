///|
/// Rows have positional String cells; equality uses exact String equality.
#derive(Eq, ToJson)
pub(all) struct Row {
  cells : Array[String]
  annotation : Polynomial
}

///|
/// Relations use bag semantics, with equal tuples merged by polynomial addition.
#derive(Eq, ToJson)
pub(all) struct Relation {
  columns : Array[String]
  rows : Array[Row]
}

///|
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
/// Each source row must have a distinct token. Join the same relation to model reuse.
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
/// Natural join; no common columns yields Cartesian product.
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
/// Rename for self joins and schema alignment; output names must be distinct.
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
/// What-if removal uses Boolean support; bag multiplicities remain in annotations.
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
