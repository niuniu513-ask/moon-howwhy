///|
/// 关系扩展算子的白盒测试：集合筛选、单列重命名、指定键连接、关系汇总，
/// 重点核对来源注释的乘法/加法语义、输出模式和硬资源上限。

///|
/// 生成具有相同连接键但彼此不同的源行；关系按单元格合并，不能只给键列。
fn relx_key_table(rows : Int32, prefix : String) -> Relation {
  let cells = Array::makei(rows, i => ["k", prefix + i.to_string()])
  let tokens = Array::makei(rows, i => prefix + i.to_string())
  source(["k", prefix + "row"], cells, tokens).unwrap()
}

///|
/// select_in 是精确集合成员过滤：多值 OR、重复候选幂等、空集合清空但保留模式。
test "select_in filters exact values and preserves provenance" {
  let r = source(
    ["id", "value"],
    [["r1", "red"], ["r2", "blue"], ["r3", "green"]],
    ["s1", "s2", "s3"],
  ).unwrap()
  let chosen = select_in(r, "value", ["green", "red", "red"]).unwrap()
  assert_true(chosen.columns == ["id", "value"])
  assert_true(chosen.rows.length() == 2)
  assert_true(chosen.rows[0].cells == ["r1", "red"])
  assert_true(chosen.rows[0].annotation == token("s1").unwrap())
  assert_true(chosen.rows[1].cells == ["r3", "green"])
  assert_true(chosen.rows[1].annotation == token("s3").unwrap())
  let none = select_in(r, "id", []).unwrap()
  assert_true(none.columns == r.columns && none.rows.is_empty())
  assert_true(select_in(r, "missing", ["x"]) == Err("unknown column: missing"))
  // 大小写、首尾空白与模式都不匹配；未知列即使源表为空也报错。
  assert_true(
    select_in(r, "value", ["Red", "red ", "re*"]).unwrap().rows.is_empty(),
  )
  let empty = relation(["id", "value"], []).unwrap()
  assert_true(select_in(empty, "nope", ["x"]) == Err("unknown column: nope"))
}

///|
/// 单列重命名保留其它列、行和注释，拒绝空名、重名及不存在的源列。
test "rename_column changes only the requested schema entry" {
  let r = source(
    ["id", "name", "tier"],
    [["1", "Ada", "gold"], ["2", "Bo", "silver"]],
    ["u1", "u2"],
  ).unwrap()
  let renamed = rename_column(r, "name", "customer").unwrap()
  assert_true(renamed.columns == ["id", "customer", "tier"])
  assert_true(renamed.rows == r.rows)
  assert_true(renamed == relation(renamed.columns, r.rows).unwrap())
  assert_true(rename_column(r, "tier", "tier").unwrap() == r)
  assert_true(
    rename_column(r, "missing", "x") == Err("unknown column: missing"),
  )
  assert_true(rename_column(r, "name", "") == Err("empty column name"))
  assert_true(rename_column(r, "name", "tier") == Err("duplicate column: tier"))
  assert_true(
    rename_column(r, "name", "Name").unwrap().columns == ["id", "Name", "tier"],
  )
  // 交换两列不能分两次直接改：第一次先改名到临时列是调用方需要的消歧步骤。
  let temp = rename_column(r, "id", "tmp").unwrap()
  let swapped = rename_column(
    rename_column(temp, "name", "id").unwrap(),
    "tmp",
    "name",
  ).unwrap()
  assert_true(swapped.columns == ["name", "id", "tier"])
  let broken : Relation = { columns: ["id", "id"], rows: [], }
  assert_true(rename_column(broken, "missing", "x") is Err(_))
}

///|
/// 不同键名的等值连接：只投影一侧键，保留两侧非键列，注释相乘。
test "equi_join matches differently named keys and multiplies annotations" {
  let employees = source(
    ["eid", "dept"],
    [["e1", "d1"], ["e2", "d1"], ["e3", "d2"]],
    ["te1", "te2", "te3"],
  ).unwrap()
  let departments = source(
    ["code", "label"],
    [["d2", "Sales"], ["d1", "R&D"]],
    ["td2", "td1"],
  ).unwrap()
  let joined = equi_join(employees, departments, ["dept"], ["code"]).unwrap()
  assert_true(joined.columns == ["eid", "dept", "label"])
  let expected = relation(["eid", "dept", "label"], [
    {
      cells: ["e1", "d1", "R&D"],
      annotation: multiply(token("te1").unwrap(), token("td1").unwrap()).unwrap(),
    },
    {
      cells: ["e2", "d1", "R&D"],
      annotation: multiply(token("te2").unwrap(), token("td1").unwrap()).unwrap(),
    },
    {
      cells: ["e3", "d2", "Sales"],
      annotation: multiply(token("te3").unwrap(), token("td2").unwrap()).unwrap(),
    },
  ]).unwrap()
  assert_true(joined == expected)
  // 内连接不保留未匹配的左侧行；反向键仍按参数对应，不按名字猜。
  let unmatched = equi_join(employees, departments, ["dept"], ["label"])
  assert_true(unmatched.unwrap().rows.is_empty())
}

///|
/// 复合键连接可产生多条匹配；输出模式跳过全部右侧键列，并保留每对行的乘积来源。
test "equi_join supports composite keys and many-to-many matches" {
  let left = source(
    ["x", "y", "va"],
    [["1", "2", "A1"], ["1", "3", "A2"], ["2", "2", "A3"]],
    ["la1", "la2", "la3"],
  ).unwrap()
  let right = source(
    ["p", "q", "extra"],
    [["1", "2", "B1"], ["1", "2", "B2"], ["2", "2", "B3"]],
    ["rb1", "rb2", "rb3"],
  ).unwrap()
  let joined = equi_join(left, right, ["x", "y"], ["p", "q"]).unwrap()
  assert_true(joined.columns == ["x", "y", "va", "extra"])
  assert_true(joined.rows.length() == 3)
  // A1=(1,2,A1) 与 B1、B2 有相同键；不同结果单元格分别保存推导。
  assert_true(joined.rows[0].cells == ["1", "2", "A1", "B1"])
  assert_true(
    joined.rows[0].annotation ==
    multiply(token("la1").unwrap(), token("rb1").unwrap()).unwrap(),
  )
  assert_true(joined.rows[1].cells == ["1", "2", "A1", "B2"])
  assert_true(joined.rows[2].cells == ["2", "2", "A3", "B3"])
  // 只给一个键会按 (x,p) 匹配：A1、A2 的 x=1 各命中 B1/B2 两行；A3 的 x=2 命中 B3。
  let coarse = equi_join(left, right, ["x"], ["p"]).unwrap()
  assert_true(coarse.rows.length() == 5)
}

///|
/// 同名键在右侧不再重复输出；空键退化为笛卡尔积，重名列则拒绝歧义。
test "equi_join handles same-name keys, empty keys and ambiguity" {
  let left = source(["id", "va"], [["1", "x"], ["2", "y"]], ["l1", "l2"]).unwrap()
  let right = source(["id", "extra"], [["1", "p"], ["1", "q"], ["3", "r"]], [
    "r1", "r2", "r3",
  ]).unwrap()
  let joined = equi_join(left, right, ["id"], ["id"]).unwrap()
  assert_true(joined.columns == ["id", "va", "extra"])
  assert_true(joined.rows.length() == 2)
  assert_true(joined.rows[0].cells == ["1", "x", "p"])
  assert_true(joined.rows[1].cells == ["1", "x", "q"])
  // 空键是笛卡尔积；两侧都有非键列 id，无法生成无歧义的输出模式。
  assert_true(
    equi_join(left, right, [], []) == Err("ambiguous output column: id"),
  )
  let colors = source(["color"], [["red"], ["blue"]], ["c1", "c2"]).unwrap()
  let crossed = equi_join(left, colors, [], []).unwrap()
  assert_true(crossed.columns == ["id", "va", "color"])
  assert_true(crossed.rows.length() == 4)
  // 结果按输出单元格排序，所以同一条左行的 blue 元组先于 red 元组。
  assert_true(crossed.rows[0].cells == ["1", "x", "blue"])
  assert_true(
    crossed.rows[0].annotation ==
    multiply(token("l1").unwrap(), token("c2").unwrap()).unwrap(),
  )
  let colliding = source(["id", "other"], [["1", "z"]], ["z1"]).unwrap()
  assert_true(
    equi_join(left, colliding, [], []) == Err("ambiguous output column: id"),
  )
  // 若右侧同名 id 被作为连接键，则不参与歧义检查。
  let usable = equi_join(left, colliding, ["id"], ["id"]).unwrap()
  assert_true(
    usable.columns == ["id", "va", "other"] && usable.rows.length() == 1,
  )
}

///|
/// 键数量、重复键、未知键和无效关系均给出可定位错误，不生成部分连接。
test "equi_join validates keys and both input relations" {
  let a = source(["id", "va"], [["1", "x"]], ["a1"]).unwrap()
  let b = source(["code", "vb"], [["1", "y"]], ["b1"]).unwrap()
  assert_true(equi_join(a, b, ["id"], []) == Err("join key count mismatch"))
  assert_true(
    equi_join(a, b, ["id", "id"], ["code", "code"]) ==
    Err("duplicate left join key: id"),
  )
  assert_true(
    equi_join(a, b, ["id", "va"], ["code", "code"]) ==
    Err("duplicate right join key: code"),
  )
  assert_true(
    equi_join(a, b, ["missing"], ["code"]) ==
    Err("unknown left join column: missing"),
  )
  assert_true(
    equi_join(a, b, ["id"], ["missing"]) ==
    Err("unknown right join column: missing"),
  )
  assert_true(
    equi_join(a, b, ["id", "id"], ["code", "missing"]) ==
    Err("duplicate left join key: id"),
  )
  let bad : Relation = { columns: ["id", "id"], rows: [], }
  assert_true(equi_join(bad, b, ["missing"], ["code"]) is Err(_))
  assert_true(equi_join(a, bad, ["id"], ["missing"]) is Err(_))
}

///|
/// 连接先限制配对工作量，再多重集合并前限制原始输出行数；边界错误不截断。
test "equi_join enforces pair work and output row limits" {
  let left_big = relx_key_table(257, "l")
  let right_big = relx_key_table(256, "r")
  assert_true(257 * 256 > 65536)
  assert_true(
    equi_join(left_big, right_big, ["k"], ["k"]) == Err("join work limit 65536"),
  )
  // 256×256 恰好等于工作量上限，允许进入配对；全部匹配的 65536 行输出会超限。
  let left_edge = relx_key_table(256, "le")
  let right_edge = relx_key_table(256, "re")
  assert_true(
    equi_join(left_edge, right_edge, ["k"], ["k"]) ==
    Err("join output row limit 4096"),
  )
  let left_65 = relx_key_table(65, "lo")
  let right_65 = relx_key_table(65, "ro")
  assert_true(
    equi_join(left_65, right_65, ["k"], ["k"]) ==
    Err("join output row limit 4096"),
  )
  let left_two = relx_key_table(2, "oka")
  let right_two = relx_key_table(2, "okb")
  let small = equi_join(left_two, right_two, ["k"], ["k"]).unwrap()
  assert_true(
    small.columns == ["k", "okarow", "okbrow"] && small.rows.length() == 4,
  )
}

///|
/// 汇总所有输出行：共享申请的重复订单形成 c*o1 + c*o2，规划删除可一次覆盖整表。
test "relation_annotation aggregates a whole bag and feeds weighted planning" {
  let c = token("c").unwrap()
  let o1 = token("o1").unwrap()
  let o2 = token("o2").unwrap()
  let r = relation(["order_id"], [
    { cells: ["1"], annotation: multiply(c, o1).unwrap(), },
    { cells: ["2"], annotation: multiply(c, o2).unwrap(), },
  ]).unwrap()
  let total = relation_annotation(r).unwrap()
  let expected = add(multiply(c, o1).unwrap(), multiply(c, o2).unwrap()).unwrap()
  assert_true(total == expected)
  let plans = best_deletion_plans(total, { "c": 2 }, [], [], 2, 8).unwrap()
  assert_true(
    plans == [{ removed: ["c"], cost: 2, }, { removed: ["o1", "o2"], cost: 2, }],
  )
  assert_true(
    relation_annotation(relation(["id"], []).unwrap()).unwrap() ==
    constant(0).unwrap(),
  )
  assert_true(
    relation_annotation(
      relation(["id"], [{ cells: ["only"], annotation: constant(1).unwrap(), }]).unwrap(),
    ).unwrap() ==
    constant(1).unwrap(),
  )
}

///|
/// 汇总遵循 bag 重复计数，且累计到超过系数上限时明确报错；无效关系不被静默修复。
test "relation_annotation preserves multiplicity and reports overflow" {
  let unit = token("a").unwrap()
  let duplicated = relation(["id"], [
    { cells: ["same"], annotation: unit, },
    { cells: ["same"], annotation: unit, },
  ]).unwrap()
  assert_true(duplicated.rows.length() == 1)
  let total = relation_annotation(duplicated).unwrap()
  assert_true(
    total == polynomial([{ coefficient: 2, factors: ["a"], }]).unwrap(),
  )
  let heavy = token("heavy").unwrap()
  let heavy = polynomial([
    { coefficient: 1000000000, factors: heavy.terms[0].factors, },
  ]).unwrap()
  let distinct = relation(["id"], [
    { cells: ["x"], annotation: heavy, },
    { cells: ["y"], annotation: heavy, },
  ]).unwrap()
  assert_true(distinct.rows.length() == 2)
  assert_true(relation_annotation(distinct) is Err(_))
  let broken : Relation = {
    columns: ["id"],
    rows: [{ cells: ["a", "extra"], annotation: unit, }],
  }
  assert_true(relation_annotation(broken) is Err(_))
}

///|
/// 连接乘法溢出时不输出部分表：两侧各为 10^9×a，乘积超出系数上限。
test "equi_join propagates annotation multiplication overflow" {
  let heavy = polynomial([{ coefficient: 1000000000, factors: ["a"], }]).unwrap()
  let a = relation(["id"], [{ cells: ["1"], annotation: heavy, }]).unwrap()
  let b = relation(["code"], [{ cells: ["1"], annotation: heavy, }]).unwrap()
  assert_true(equi_join(a, b, ["id"], ["code"]) is Err(_))
}
