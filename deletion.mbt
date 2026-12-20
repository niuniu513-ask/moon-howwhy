///|
priv struct DeletionSearch {
  supports : Array[Array[String]]
  max_size : Int32
  chosen : Array[String]
  positions : Map[String, Int32]
  excluded : Map[String, Bool]
  answers : Array[Array[String]]
  mut work : Int32
}

///|
/// 枚举所有不超过 max_size 条记录的包含最小删除方案，按长度和字典序排序。
/// 每个方案都能使所有推导失效，并且移回其中任一记录都会恢复至少一条推导。
/// 已经不存在的结果返回 `[[]]`。存在无来源常量推导或预算内无解时返回 `[]`。
/// max_size 取 0..16，搜索最多检查 2,000,000 个工作单位，最多返回 4096 组。
/// 超限返回错误，不返回部分方案。
pub fn minimal_deletions(
  polynomial : Polynomial,
  max_size : Int32,
) -> Result[Array[Array[String]], String] {
  if max_size < 0 || max_size > 16 {
    return Err("max deletions must be in 0..16")
  }
  let normalized = match canonical(polynomial.terms) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let supports : Array[Array[String]] = []
  for term in normalized.terms {
    if term.factors.is_empty() {
      return Ok([])
    }
    let support : Array[String] = []
    for factor in term.factors {
      if support.is_empty() || support[support.length() - 1] != factor {
        support.push(factor)
      }
    }
    supports.push(support)
  }
  let search : DeletionSearch = {
    supports,
    max_size,
    chosen: [],
    positions: Map([]),
    excluded: Map([]),
    answers: [],
    work: 0,
  }
  match search_deletions(search) {
    Err(e) => Err(e)
    Ok(_) => {
      search.answers.sort_by((a, b) => {
        let size_order = a.length().compare(b.length())
        if size_order == 0 {
          compare_factors(a, b)
        } else {
          size_order
        }
      })
      Ok(search.answers)
    }
  }
}

///|
fn search_deletions(search : DeletionSearch) -> Result[Unit, String] {
  let private_support = Array::make(search.chosen.length(), false)
  let mut next : Array[String]? = None
  let mut fewest = 65
  for support in search.supports {
    search.work = search.work + support.length() + 1
    if search.work > 2000000 {
      return Err("deletion search work limit 2000000")
    }
    let mut hit = -1
    let mut multiple = false
    for factor in support {
      if search.positions.get(factor) is Some(index) {
        if hit >= 0 {
          multiple = true
          break
        }
        hit = index
      }
    }
    if hit >= 0 {
      if !multiple {
        private_support[hit] = true
      }
      continue
    }
    if search.chosen.length() == search.max_size {
      return Ok(())
    }
    let available = support.filter(factor => !search.excluded.contains(factor))
    if available.is_empty() {
      return Ok(())
    }
    if available.length() < fewest {
      fewest = available.length()
      next = Some(available)
    }
  }
  // A chosen token without a private support can never become essential by adding tokens.
  if private_support.any(found => !found) {
    return Ok(())
  }
  match next {
    None => {
      if search.answers.length() == 4096 {
        return Err("deletion result limit 4096")
      }
      let answer = search.chosen.copy()
      answer.sort_by((a, b) => a.lexical_compare(b))
      search.answers.push(answer)
    }
    Some(candidates) => {
      // Partition completions by the first candidate they use. Each answer has one path.
      for factor in candidates {
        search.positions[factor] = search.chosen.length()
        search.chosen.push(factor)
        match search_deletions(search) {
          Ok(_) => ()
          Err(e) => return Err(e)
        }
        ignore(search.chosen.pop())
        search.positions.remove(factor)
        search.excluded[factor] = true
      }
      for factor in candidates {
        search.excluded.remove(factor)
      }
    }
  }
  Ok(())
}
