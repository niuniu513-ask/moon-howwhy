///|
/// 编译式精确加权模型计数：在 DNF（替代推导集合）上做子句包含消去、单项闭式求值、独立连通分量
/// 分解与 Shannon 展开，并用记忆化共享子问题。单位子句在包含消去后
/// 要么单独成项，要么与其他项无共享变量，因此由分量分解直接处理。
/// 这里是 probability 的内部引擎，不对外暴露公式表示。
type Formula = Array[Array[Int32]]

///|
/// 一次 probability 调用的工作预算与记忆表。预算是确定性的计数单位，
/// 与机器速度无关：超过上限返回 Err，而不是可能运行很久。
priv struct CountCtx {
  mut work : Int64
  limit : Int64
  memo : Map[String, Double]
}

///|
/// 计费：每个确定性步骤累加工作量，超过上限立即 Err。
fn charge(ctx : CountCtx, amount : Int32) -> Result[Unit, String] {
  ctx.work = ctx.work + amount.to_int64()
  if ctx.work > ctx.limit {
    return Err("probability work limit 2000000")
  }
  Ok(())
}

///|
/// 词法序比较两个升序下标数组，用于公式的规范排序。
fn compare_int_arrays(a : Array[Int32], b : Array[Int32]) -> Int32 {
  let n = if a.length() < b.length() { a.length() } else { b.length() }
  for i = 0; i < n; i = i + 1 {
    if a[i] < b[i] {
      return -1
    }
    if a[i] > b[i] {
      return 1
    }
  }
  if a.length() < b.length() {
    -1
  } else if a.length() > b.length() {
    1
  } else {
    0
  }
}

///|
/// 有序数组的子集判断（k 是 t 的子集）。
fn is_subset_sorted(k : Array[Int32], t : Array[Int32]) -> Bool {
  let mut i = 0
  let mut j = 0
  while i < k.length() && j < t.length() {
    if k[i] == t[j] {
      i = i + 1
      j = j + 1
    } else if k[i] > t[j] {
      j = j + 1
    } else {
      return false
    }
  }
  i == k.length()
}

///|
/// 记忆表键：每项是升序下标的逗号串，项之间用分号。
/// 规范排序保证同一个公式只有一种编码。
fn formula_key(k : Formula) -> String {
  let parts : Array[String] = []
  for t in k {
    parts.push(t.map(v => v.to_string()).join(","))
  }
  parts.join(";")
}

///|
/// 简化 DNF：去重、去超集、按字典序排序。若出现空项（恒真）立即返回 [[]]。
/// 输出保证每项升序且互不包含，作为规范表示交给记忆表。
fn simplify(
  raw : Array[Array[Int32]],
  ctx : CountCtx,
) -> Result[Formula, String] {
  let sorted = raw.copy()
  sorted.sort_by((a, b) => {
    if a.length() < b.length() {
      return -1
    }
    if a.length() > b.length() {
      return 1
    }
    compare_int_arrays(a, b)
  })
  let unique : Formula = []
  for t in sorted {
    if t.is_empty() {
      let truth : Formula = [t]
      return Ok(truth)
    }
    if unique.is_empty() ||
      compare_int_arrays(unique[unique.length() - 1], t) != 0 {
      unique.push(t)
    }
  }
  let buckets : Map[Int32, Array[Array[Int32]]] = Map([])
  let kept : Formula = []
  for t in unique {
    // 只检查长度更短的已保留项；它们按首元素分桶，子集必定在 t 的某个
    // 元素对应的桶里。
    let mut subsumed = false
    let mut stop = false
    for v in t {
      if !stop {
        match buckets.get(v) {
          Some(list) =>
            for k in list {
              if !stop {
                match charge(ctx, 1) {
                  Ok(_) => ()
                  Err(e) => return Err(e)
                }
                if k.length() < t.length() && is_subset_sorted(k, t) {
                  subsumed = true
                  stop = true
                }
              }
            }
          None => ()
        }
      }
    }
    if !subsumed {
      kept.push(t)
      let first = t[0]
      match buckets.get(first) {
        Some(list) => list.push(t)
        None => buckets[first] = [t]
      }
    }
  }
  kept.sort_by(compare_int_arrays)
  Ok(kept)
}

///|
/// 递归计数：k 必须是简化后的规范 DNF（每项升序、互不包含、项按字典序）。
fn count_formula(
  k : Formula,
  ps : Array[Double],
  ctx : CountCtx,
) -> Result[Double, String] {
  match charge(ctx, 1) {
    Ok(_) => ()
    Err(e) => return Err(e)
  }
  if k.is_empty() {
    return Ok(0.0)
  }
  if k[0].is_empty() {
    return Ok(1.0)
  }
  // 单项合取闭式：积事件概率就是各文字概率之积。独立分量里大量
  // 单项（尤其单位子句）直接走这里，不建记忆键也不产生子递归。
  if k.length() == 1 {
    let t = k[0]
    match charge(ctx, t.length()) {
      Ok(_) => ()
      Err(e) => return Err(e)
    }
    let mut r = 1.0
    for v in t {
      r = r * ps[v]
    }
    return Ok(clamp01(r))
  }
  let key = formula_key(k)
  match charge(ctx, key.length()) {
    Ok(_) => ()
    Err(e) => return Err(e)
  }
  match ctx.memo.get(key) {
    Some(v) => return Ok(v)
    None => ()
  }
  // 独立分量分解：共享 token 的项并查集合并；不同分量包含的 token 不相交，
  // 因此各自「至少一项成立」相互独立，P = 1 - Π(1 - P_i)。
  let n = k.length()
  if n > 1 {
    let parent : Array[Int32] = Array::makei(n, i => i)
    let owner : Map[Int32, Int32] = Map([])
    let mut literal_work = 0
    for i = 0; i < n; i = i + 1 {
      for v in k[i] {
        literal_work = literal_work + 1
        match owner.get(v) {
          Some(j) => {
            let mut ra = i
            while parent[ra] != ra {
              ra = parent[ra]
            }
            let mut rb = j
            while parent[rb] != rb {
              rb = parent[rb]
            }
            if ra != rb {
              parent[ra] = rb
            }
          }
          None => owner[v] = i
        }
      }
    }
    match charge(ctx, literal_work + n) {
      Ok(_) => ()
      Err(e) => return Err(e)
    }
    let root_to_comp : Map[Int32, Int32] = Map([])
    let comps : Array[Formula] = []
    for i = 0; i < n; i = i + 1 {
      let mut r = i
      while parent[r] != r {
        r = parent[r]
      }
      match root_to_comp.get(r) {
        Some(c) => comps[c].push(k[i])
        None => {
          root_to_comp[r] = comps.length()
          comps.push([k[i]])
        }
      }
    }
    if comps.length() > 1 {
      let mut union_probability = 0.0
      for c in comps {
        let rc = match count_formula(c, ps, ctx) {
          Ok(v) => v
          Err(e) => return Err(e)
        }
        // Accumulate the union directly so a tiny nonzero mass is not lost in 1 - q.
        union_probability = union_probability + (1.0 - union_probability) * rc
      }
      let r = clamp01(union_probability)
      ctx.memo[key] = r
      return Ok(r)
    }
  }
  // Shannon 展开：在出现次数最多的 token 上分支，平局取下标最小者。
  let counts : Map[Int32, Int32] = Map([])
  let used : Array[Int32] = []
  for t in k {
    for v in t {
      match counts.get(v) {
        Some(c) => counts[v] = c + 1
        None => {
          counts[v] = 1
          used.push(v)
        }
      }
    }
    match charge(ctx, t.length()) {
      Ok(_) => ()
      Err(e) => return Err(e)
    }
  }
  let mut best = used[0]
  let mut best_count = counts.get(best).unwrap()
  for v in used {
    let c = counts.get(v).unwrap()
    if c > best_count || (c == best_count && v < best) {
      best = v
      best_count = c
    }
  }
  let px = ps[best]
  // x=0：含 x 的项全部失效，其余项保持规范。
  let t0 : Formula = []
  // x=1：含 x 的项去掉 x；不含 x 的项照旧。随后简化并检查预算。
  let t1raw : Formula = []
  for t in k {
    if t.contains(best) {
      let reduced : Array[Int32] = []
      for v in t {
        if v != best {
          reduced.push(v)
        }
      }
      t1raw.push(reduced)
    } else {
      t0.push(t)
      t1raw.push(t)
    }
  }
  match charge(ctx, k.length()) {
    Ok(_) => ()
    Err(e) => return Err(e)
  }
  let r0 = match count_formula(t0, ps, ctx) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let t1 = match simplify(t1raw, ctx) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let r1 = match count_formula(t1, ps, ctx) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let r = clamp01((1.0 - px) * r0 + px * r1)
  ctx.memo[key] = r
  Ok(r)
}

///|
/// 把浮点结果夹回 [0,1]，消除 1 附近累计的舍入毛刺。
fn clamp01(v : Double) -> Double {
  if v < 0.0 {
    0.0
  } else if v > 1.0 {
    1.0
  } else {
    v
  }
}

///|
/// 从规范多项式构造 DNF 并调用精确模型计数器。
/// names 与 ps 一一对应且已通过概率校验。
fn compiled_probability(
  p : Polynomial,
  names : Array[String],
  ps : Array[Double],
) -> Result[Double, String] {
  let index : Map[String, Int32] = Map([])
  for i = 0; i < names.length(); i = i + 1 {
    index[names[i]] = i
  }
  let raw : Formula = []
  for term in p.terms {
    let vars : Array[Int32] = []
    for f in term.factors {
      match index.get(f) {
        Some(i) => vars.push(i)
        None => return Err("missing token: " + f)
      }
    }
    vars.sort_by((a, b) => if a < b { -1 } else if a > b { 1 } else { 0 })
    let uniq : Array[Int32] = []
    for v in vars {
      if uniq.is_empty() || uniq[uniq.length() - 1] != v {
        uniq.push(v)
      }
    }
    // p=0 的 token 使该项不可能；p=1 的 token 恒真，从项里删去。
    let mut dead = false
    let live : Array[Int32] = []
    for v in uniq {
      if ps[v] == 0.0 {
        dead = true
      } else if ps[v] != 1.0 {
        live.push(v)
      }
    }
    if !dead {
      if live.is_empty() {
        return Ok(1.0)
      }
      raw.push(live)
    }
  }
  if raw.is_empty() {
    return Ok(0.0)
  }
  let ctx : CountCtx = { work: 0L, limit: 2000000L, memo: Map([]), }
  let simp = match simplify(raw, ctx) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let r = match count_formula(simp, ps, ctx) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok(clamp01(r))
}
