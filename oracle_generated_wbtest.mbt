///|
test "oracle raw derivation case 0" {
  let a = source(
    ["k", "v"],
    [["1", "B"], ["1", "A"], ["1", "B"], ["0", "B"], ["0", "A"], ["2", "A"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(["k", "w"], [["0", "Y"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l4", "r0"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 1" {
  let a = source(
    ["k", "v"],
    [["2", "B"], ["1", "A"], ["0", "A"], ["0", "A"], ["0", "A"]],
    ["l0", "l1", "l2", "l3", "l4"],
  ).unwrap()
  let b = source(["k", "w"], [["1", "Y"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 2" {
  let a = source(
    ["k", "v"],
    [["2", "A"], ["1", "A"], ["2", "A"], ["2", "A"], ["1", "B"], ["1", "A"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(
    ["k", "w"],
    [["0", "X"], ["1", "X"], ["1", "X"], ["1", "X"], ["1", "Y"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r1"], },
          { coefficient: 1, factors: ["l1", "r2"], },
          { coefficient: 1, factors: ["l1", "r3"], },
          { coefficient: 1, factors: ["l5", "r1"], },
          { coefficient: 1, factors: ["l5", "r2"], },
          { coefficient: 1, factors: ["l5", "r3"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r4"], },
          { coefficient: 1, factors: ["l5", "r4"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l4", "r1"], },
          { coefficient: 1, factors: ["l4", "r2"], },
          { coefficient: 1, factors: ["l4", "r3"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l4", "r4"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 3" {
  let a = source(["k", "v"], [["1", "B"], ["1", "A"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["1", "X"], ["0", "Y"], ["2", "X"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r1"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r0"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r1"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 4" {
  let a = source(["k", "v"], [["0", "B"], ["0", "B"]], ["l0", "l1"]).unwrap()
  let b = source(
    ["k", "w"],
    [["0", "Y"], ["0", "Y"], ["2", "X"], ["1", "X"], ["1", "X"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l1", "r1"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 5" {
  let a = source(
    ["k", "v"],
    [["1", "A"], ["0", "A"], ["1", "B"], ["1", "B"], ["1", "B"], ["2", "B"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(
    ["k", "w"],
    [["1", "X"], ["1", "X"], ["0", "X"], ["2", "X"], ["2", "Y"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l1", "r2"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l2", "r0"], },
          { coefficient: 1, factors: ["l2", "r1"], },
          { coefficient: 1, factors: ["l3", "r0"], },
          { coefficient: 1, factors: ["l3", "r1"], },
          { coefficient: 1, factors: ["l4", "r0"], },
          { coefficient: 1, factors: ["l4", "r1"], },
          { coefficient: 1, factors: ["l5", "r3"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l5", "r4"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 6" {
  let a = source(["k", "v"], [["2", "B"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["1", "Y"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 7" {
  let a = source(["k", "v"], [["0", "B"], ["1", "A"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["1", "Y"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 8" {
  let a = source(["k", "v"], [["0", "A"], ["1", "B"], ["1", "B"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(["k", "w"], [["1", "X"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l2", "r0"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 9" {
  let a = source(["k", "v"], [["1", "A"], ["2", "B"], ["0", "A"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(
    ["k", "w"],
    [["1", "Y"], ["2", "Y"], ["1", "Y"], ["0", "Y"], ["2", "Y"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l0", "r2"], },
          { coefficient: 1, factors: ["l2", "r3"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r1"], },
          { coefficient: 1, factors: ["l1", "r4"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 10" {
  let a = source(["k", "v"], [["0", "A"], ["2", "B"], ["0", "B"], ["2", "B"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["1", "X"], ["0", "X"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r1"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r1"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 11" {
  let a = source(["k", "v"], [["1", "B"], ["2", "B"], ["2", "B"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(["k", "w"], [["0", "Y"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 12" {
  let a = source(["k", "v"], [["2", "A"], ["0", "B"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["2", "Y"], ["0", "Y"], ["0", "X"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r1"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r3"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r2"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 13" {
  let a = source(["k", "v"], [["2", "A"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["0", "Y"], ["1", "Y"], ["0", "X"]], [
    "r0", "r1", "r2",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 14" {
  let a = source(["k", "v"], [["2", "A"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["2", "X"], ["1", "Y"], ["2", "X"], ["1", "Y"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l0", "r2"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 15" {
  let a = source(["k", "v"], [["1", "A"], ["1", "B"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["1", "Y"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 16" {
  let a = source(
    ["k", "v"],
    [["1", "B"], ["1", "B"], ["0", "B"], ["2", "A"], ["2", "A"], ["1", "B"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(["k", "w"], [["1", "X"], ["1", "Y"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l5", "r0"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l1", "r1"], },
          { coefficient: 1, factors: ["l5", "r1"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 17" {
  let a = source(
    ["k", "v"],
    [["0", "B"], ["1", "A"], ["2", "B"], ["1", "A"], ["1", "A"], ["2", "A"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["1", "X"], ["1", "Y"]], [
    "r0", "r1", "r2",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r1"], },
          { coefficient: 1, factors: ["l3", "r1"], },
          { coefficient: 1, factors: ["l4", "r1"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l1", "r2"], },
          { coefficient: 1, factors: ["l3", "r0"], },
          { coefficient: 1, factors: ["l3", "r2"], },
          { coefficient: 1, factors: ["l4", "r0"], },
          { coefficient: 1, factors: ["l4", "r2"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 18" {
  let a = source(["k", "v"], [["2", "B"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["2", "Y"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r1"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 19" {
  let a = source(["k", "v"], [["2", "A"], ["2", "B"], ["0", "B"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(["k", "w"], [["2", "Y"], ["0", "X"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r1"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 20" {
  let a = source(["k", "v"], [["2", "B"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["1", "X"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 21" {
  let a = source(
    ["k", "v"],
    [["0", "B"], ["1", "B"], ["2", "A"], ["1", "B"], ["0", "B"]],
    ["l0", "l1", "l2", "l3", "l4"],
  ).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["1", "Y"], ["2", "X"], ["2", "Y"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r2"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r3"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l1", "r1"], },
          { coefficient: 1, factors: ["l3", "r0"], },
          { coefficient: 1, factors: ["l3", "r1"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 22" {
  let a = source(
    ["k", "v"],
    [["2", "A"], ["1", "B"], ["2", "A"], ["2", "B"], ["2", "A"]],
    ["l0", "l1", "l2", "l3", "l4"],
  ).unwrap()
  let b = source(
    ["k", "w"],
    [["0", "X"], ["2", "X"], ["2", "Y"], ["1", "Y"], ["1", "X"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l2", "r1"], },
          { coefficient: 1, factors: ["l4", "r1"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r2"], },
          { coefficient: 1, factors: ["l2", "r2"], },
          { coefficient: 1, factors: ["l4", "r2"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r4"], },
          { coefficient: 1, factors: ["l3", "r1"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r3"], },
          { coefficient: 1, factors: ["l3", "r2"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 23" {
  let a = source(["k", "v"], [["1", "B"], ["1", "A"], ["2", "A"], ["1", "A"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(
    ["k", "w"],
    [["1", "X"], ["1", "X"], ["1", "X"], ["2", "Y"], ["1", "Y"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l1", "r1"], },
          { coefficient: 1, factors: ["l1", "r2"], },
          { coefficient: 1, factors: ["l3", "r0"], },
          { coefficient: 1, factors: ["l3", "r1"], },
          { coefficient: 1, factors: ["l3", "r2"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r4"], },
          { coefficient: 1, factors: ["l2", "r3"], },
          { coefficient: 1, factors: ["l3", "r4"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l0", "r2"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r4"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 24" {
  let a = source(["k", "v"], [["2", "A"], ["0", "A"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["1", "X"], ["1", "Y"]], [
    "r0", "r1", "r2",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 25" {
  let a = source(["k", "v"], [["2", "A"]], ["l0"]).unwrap()
  let b = source(
    ["k", "w"],
    [["0", "X"], ["1", "X"], ["2", "X"], ["0", "X"], ["1", "Y"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r2"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 26" {
  let a = source(["k", "v"], [["0", "B"], ["2", "B"], ["2", "A"], ["2", "B"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["2", "X"], ["0", "Y"], ["2", "Y"], ["1", "X"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r0"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r2"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l3", "r0"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l1", "r2"], },
          { coefficient: 1, factors: ["l3", "r2"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 27" {
  let a = source(["k", "v"], [["0", "B"], ["0", "B"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["0", "Y"], ["0", "Y"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l1", "r1"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 28" {
  let a = source(["k", "v"], [["1", "B"], ["2", "B"], ["1", "B"], ["0", "B"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(
    ["k", "w"],
    [["2", "X"], ["1", "Y"], ["1", "X"], ["0", "Y"], ["2", "X"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r2"], },
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l1", "r4"], },
          { coefficient: 1, factors: ["l2", "r2"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l2", "r1"], },
          { coefficient: 1, factors: ["l3", "r3"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 29" {
  let a = source(["k", "v"], [["1", "B"], ["1", "B"], ["2", "A"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(["k", "w"], [["2", "X"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 30" {
  let a = source(["k", "v"], [["0", "A"], ["0", "A"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["0", "Y"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l1", "r0"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 31" {
  let a = source(["k", "v"], [["0", "A"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["0", "X"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 32" {
  let a = source(["k", "v"], [["1", "B"], ["0", "B"], ["1", "B"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(
    ["k", "w"],
    [["1", "X"], ["0", "X"], ["0", "X"], ["1", "Y"], ["1", "Y"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l1", "r1"], },
          { coefficient: 1, factors: ["l1", "r2"], },
          { coefficient: 1, factors: ["l2", "r0"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r3"], },
          { coefficient: 1, factors: ["l0", "r4"], },
          { coefficient: 1, factors: ["l2", "r3"], },
          { coefficient: 1, factors: ["l2", "r4"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 33" {
  let a = source(["k", "v"], [["2", "A"], ["2", "B"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["0", "X"], ["0", "X"], ["0", "Y"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 34" {
  let a = source(
    ["k", "v"],
    [["1", "A"], ["2", "A"], ["2", "A"], ["1", "B"], ["1", "B"], ["2", "B"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(
    ["k", "w"],
    [["0", "Y"], ["0", "Y"], ["2", "Y"], ["2", "X"], ["1", "Y"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r3"], },
          { coefficient: 1, factors: ["l2", "r3"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r4"], },
          { coefficient: 1, factors: ["l1", "r2"], },
          { coefficient: 1, factors: ["l2", "r2"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l5", "r3"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l3", "r4"], },
          { coefficient: 1, factors: ["l4", "r4"], },
          { coefficient: 1, factors: ["l5", "r2"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 35" {
  let a = source(["k", "v"], [["2", "B"], ["0", "B"], ["0", "A"], ["0", "B"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["1", "X"], ["1", "X"], ["2", "X"], ["1", "Y"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r2"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 36" {
  let a = source(["k", "v"], [["1", "B"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["2", "Y"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 37" {
  let a = source(["k", "v"], [["1", "B"], ["1", "B"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["2", "X"], ["0", "X"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 38" {
  let a = source(["k", "v"], [["1", "A"], ["2", "A"], ["1", "A"], ["1", "B"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["0", "X"], ["1", "Y"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l2", "r1"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r1"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 39" {
  let a = source(["k", "v"], [["1", "A"], ["1", "B"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["1", "X"], ["2", "Y"]], [
    "r0", "r1", "r2",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r1"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r1"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 40" {
  let a = source(
    ["k", "v"],
    [["0", "B"], ["1", "B"], ["2", "A"], ["0", "A"], ["2", "A"]],
    ["l0", "l1", "l2", "l3", "l4"],
  ).unwrap()
  let b = source(
    ["k", "w"],
    [["0", "Y"], ["1", "X"], ["0", "Y"], ["1", "Y"], ["2", "X"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l2", "r4"], },
          { coefficient: 1, factors: ["l4", "r4"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l3", "r0"], },
          { coefficient: 1, factors: ["l3", "r2"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r1"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l0", "r2"], },
          { coefficient: 1, factors: ["l1", "r3"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 41" {
  let a = source(
    ["k", "v"],
    [["2", "B"], ["1", "B"], ["2", "A"], ["1", "B"], ["1", "B"]],
    ["l0", "l1", "l2", "l3", "l4"],
  ).unwrap()
  let b = source(["k", "w"], [["2", "Y"], ["2", "X"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r1"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r0"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r1"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 42" {
  let a = source(
    ["k", "v"],
    [["0", "B"], ["1", "A"], ["1", "B"], ["1", "B"], ["0", "B"]],
    ["l0", "l1", "l2", "l3", "l4"],
  ).unwrap()
  let b = source(["k", "w"], [["2", "Y"], ["0", "Y"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l4", "r1"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 43" {
  let a = source(["k", "v"], [["1", "B"], ["2", "A"], ["2", "B"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(["k", "w"], [["2", "Y"], ["1", "X"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r0"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r1"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 44" {
  let a = source(["k", "v"], [["0", "B"], ["1", "B"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["0", "Y"], ["1", "X"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r1"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 45" {
  let a = source(["k", "v"], [["0", "B"], ["2", "B"], ["0", "A"], ["2", "A"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["2", "Y"], ["2", "X"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r1"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r0"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r1"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 46" {
  let a = source(["k", "v"], [["0", "A"], ["2", "A"], ["0", "B"], ["2", "B"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["2", "X"], ["2", "Y"]], [
    "r0", "r1", "r2",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r1"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r2"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r1"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r2"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 47" {
  let a = source(
    ["k", "v"],
    [["0", "B"], ["2", "A"], ["0", "B"], ["1", "B"], ["1", "A"]],
    ["l0", "l1", "l2", "l3", "l4"],
  ).unwrap()
  let b = source(
    ["k", "w"],
    [["1", "X"], ["0", "Y"], ["0", "X"], ["1", "Y"], ["1", "X"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l4", "r0"], },
          { coefficient: 1, factors: ["l4", "r4"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l4", "r3"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r2"], },
          { coefficient: 1, factors: ["l2", "r2"], },
          { coefficient: 1, factors: ["l3", "r0"], },
          { coefficient: 1, factors: ["l3", "r4"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l2", "r1"], },
          { coefficient: 1, factors: ["l3", "r3"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 48" {
  let a = source(["k", "v"], [["2", "A"], ["1", "A"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["2", "X"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 49" {
  let a = source(
    ["k", "v"],
    [["0", "A"], ["2", "A"], ["0", "B"], ["2", "A"], ["2", "B"], ["1", "B"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(["k", "w"], [["0", "X"], ["2", "X"], ["1", "Y"], ["0", "X"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l0", "r3"], },
          { coefficient: 1, factors: ["l1", "r1"], },
          { coefficient: 1, factors: ["l3", "r1"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l2", "r0"], },
          { coefficient: 1, factors: ["l2", "r3"], },
          { coefficient: 1, factors: ["l4", "r1"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l5", "r2"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 50" {
  let a = source(["k", "v"], [["1", "B"], ["1", "B"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["2", "Y"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 51" {
  let a = source(["k", "v"], [["2", "A"], ["0", "A"], ["2", "B"], ["0", "B"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["0", "X"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r0"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 52" {
  let a = source(["k", "v"], [["2", "B"], ["1", "A"], ["2", "A"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["1", "Y"], ["1", "Y"]], [
    "r0", "r1", "r2",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l1", "r1"], },
          { coefficient: 1, factors: ["l1", "r2"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 53" {
  let a = source(["k", "v"], [["2", "B"], ["1", "B"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["1", "Y"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 54" {
  let a = source(
    ["k", "v"],
    [["0", "B"], ["0", "B"], ["0", "B"], ["2", "A"], ["1", "B"], ["1", "B"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(["k", "w"], [["2", "X"], ["1", "Y"], ["0", "X"]], [
    "r0", "r1", "r2",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r0"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r2"], },
          { coefficient: 1, factors: ["l1", "r2"], },
          { coefficient: 1, factors: ["l2", "r2"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l4", "r1"], },
          { coefficient: 1, factors: ["l5", "r1"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 55" {
  let a = source(["k", "v"], [["1", "A"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["1", "X"], ["1", "X"], ["0", "X"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l0", "r2"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 56" {
  let a = source(["k", "v"], [["1", "B"], ["1", "A"], ["2", "A"], ["2", "B"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(
    ["k", "w"],
    [["0", "X"], ["1", "X"], ["1", "X"], ["2", "X"], ["0", "Y"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r1"], },
          { coefficient: 1, factors: ["l1", "r2"], },
          { coefficient: 1, factors: ["l2", "r3"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l0", "r2"], },
          { coefficient: 1, factors: ["l3", "r3"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 57" {
  let a = source(
    ["k", "v"],
    [["0", "B"], ["1", "A"], ["0", "A"], ["1", "A"], ["0", "B"], ["1", "A"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(
    ["k", "w"],
    [["0", "Y"], ["0", "X"], ["0", "X"], ["0", "X"], ["1", "Y"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l2", "r1"], },
          { coefficient: 1, factors: ["l2", "r2"], },
          { coefficient: 1, factors: ["l2", "r3"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r4"], },
          { coefficient: 1, factors: ["l2", "r0"], },
          { coefficient: 1, factors: ["l3", "r4"], },
          { coefficient: 1, factors: ["l5", "r4"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l0", "r2"], },
          { coefficient: 1, factors: ["l0", "r3"], },
          { coefficient: 1, factors: ["l4", "r1"], },
          { coefficient: 1, factors: ["l4", "r2"], },
          { coefficient: 1, factors: ["l4", "r3"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l4", "r0"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 58" {
  let a = source(["k", "v"], [["2", "A"], ["0", "A"], ["0", "B"], ["2", "B"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["2", "Y"], ["0", "X"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r1"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r1"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 59" {
  let a = source(["k", "v"], [["2", "B"], ["1", "A"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["2", "Y"], ["0", "X"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 60" {
  let a = source(["k", "v"], [["1", "A"], ["0", "A"], ["0", "B"], ["2", "A"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["2", "Y"], ["1", "Y"], ["1", "Y"], ["0", "X"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r3"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l0", "r2"], },
          { coefficient: 1, factors: ["l3", "r0"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r3"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 61" {
  let a = source(
    ["k", "v"],
    [["0", "B"], ["2", "A"], ["2", "A"], ["2", "A"], ["1", "B"], ["1", "B"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(["k", "w"], [["2", "X"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l2", "r0"], },
          { coefficient: 1, factors: ["l3", "r0"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 62" {
  let a = source(["k", "v"], [["1", "B"], ["2", "B"]], ["l0", "l1"]).unwrap()
  let b = source(
    ["k", "w"],
    [["2", "Y"], ["1", "Y"], ["0", "X"], ["0", "Y"], ["2", "X"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r4"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l1", "r0"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 63" {
  let a = source(["k", "v"], [["0", "A"], ["0", "B"], ["1", "A"], ["1", "A"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["1", "Y"], ["1", "X"], ["0", "X"]], [
    "r0", "r1", "r2",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r2"], },
          { coefficient: 1, factors: ["l2", "r1"], },
          { coefficient: 1, factors: ["l3", "r1"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l2", "r0"], },
          { coefficient: 1, factors: ["l3", "r0"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r2"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 64" {
  let a = source(["k", "v"], [["0", "A"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["2", "X"], ["0", "X"], ["2", "Y"], ["0", "X"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l0", "r3"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 65" {
  let a = source(["k", "v"], [["1", "A"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["1", "X"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 66" {
  let a = source(
    ["k", "v"],
    [["2", "A"], ["2", "B"], ["1", "B"], ["2", "B"], ["2", "B"], ["2", "B"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(["k", "w"], [["1", "X"], ["0", "Y"], ["0", "Y"]], [
    "r0", "r1", "r2",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 67" {
  let a = source(["k", "v"], [["1", "A"], ["0", "B"], ["2", "A"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(
    ["k", "w"],
    [["1", "X"], ["0", "Y"], ["2", "X"], ["1", "Y"], ["1", "Y"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l2", "r2"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r3"], },
          { coefficient: 1, factors: ["l0", "r4"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r1"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 68" {
  let a = source(["k", "v"], [["0", "A"], ["0", "B"], ["2", "A"], ["1", "A"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["2", "X"], ["2", "X"], ["1", "Y"], ["2", "Y"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l2", "r0"], },
          { coefficient: 1, factors: ["l2", "r1"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l2", "r3"], },
          { coefficient: 1, factors: ["l3", "r2"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 69" {
  let a = source(["k", "v"], [["0", "B"], ["0", "A"], ["0", "B"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(["k", "w"], [["2", "X"], ["0", "Y"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l1", "r1"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l2", "r1"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 70" {
  let a = source(
    ["k", "v"],
    [["2", "B"], ["2", "A"], ["1", "B"], ["1", "B"], ["2", "A"]],
    ["l0", "l1", "l2", "l3", "l4"],
  ).unwrap()
  let b = source(
    ["k", "w"],
    [["1", "Y"], ["1", "Y"], ["2", "X"], ["1", "Y"], ["2", "Y"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r2"], },
          { coefficient: 1, factors: ["l4", "r2"], },
        ],
      },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r4"], },
          { coefficient: 1, factors: ["l4", "r4"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r2"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r4"], },
          { coefficient: 1, factors: ["l2", "r0"], },
          { coefficient: 1, factors: ["l2", "r1"], },
          { coefficient: 1, factors: ["l2", "r3"], },
          { coefficient: 1, factors: ["l3", "r0"], },
          { coefficient: 1, factors: ["l3", "r1"], },
          { coefficient: 1, factors: ["l3", "r3"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 71" {
  let a = source(["k", "v"], [["0", "A"], ["1", "A"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["0", "Y"], ["2", "Y"], ["0", "X"], ["1", "Y"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r2"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l1", "r3"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 72" {
  let a = source(["k", "v"], [["1", "A"], ["0", "B"]], ["l0", "l1"]).unwrap()
  let b = source(["k", "w"], [["2", "X"]], ["r0"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 73" {
  let a = source(["k", "v"], [["2", "B"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["0", "Y"], ["0", "Y"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 74" {
  let a = source(["k", "v"], [["2", "B"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["2", "X"], ["0", "X"], ["1", "Y"], ["1", "Y"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l0", "r0"], }], },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 75" {
  let a = source(["k", "v"], [["1", "B"], ["1", "A"], ["0", "A"], ["0", "B"]], [
    "l0", "l1", "l2", "l3",
  ]).unwrap()
  let b = source(["k", "w"], [["0", "Y"], ["2", "X"], ["0", "Y"], ["0", "X"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l2", "r3"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l2", "r0"], },
          { coefficient: 1, factors: ["l2", "r2"], },
        ],
      },
    },
    {
      cells: ["B", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r3"], }], },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l3", "r0"], },
          { coefficient: 1, factors: ["l3", "r2"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 76" {
  let a = source(
    ["k", "v"],
    [["1", "B"], ["0", "B"], ["0", "B"], ["1", "A"], ["2", "A"], ["2", "B"]],
    ["l0", "l1", "l2", "l3", "l4", "l5"],
  ).unwrap()
  let b = source(["k", "w"], [["1", "X"], ["0", "Y"], ["1", "Y"], ["0", "X"]], [
    "r0", "r1", "r2", "r3",
  ]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["A", "X"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r0"], }], },
    },
    {
      cells: ["A", "Y"],
      annotation: { terms: [{ coefficient: 1, factors: ["l3", "r2"], }], },
    },
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r0"], },
          { coefficient: 1, factors: ["l1", "r3"], },
          { coefficient: 1, factors: ["l2", "r3"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r2"], },
          { coefficient: 1, factors: ["l1", "r1"], },
          { coefficient: 1, factors: ["l2", "r1"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 77" {
  let a = source(["k", "v"], [["0", "B"], ["2", "B"], ["1", "B"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(["k", "w"], [["2", "Y"], ["1", "Y"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l1", "r0"], },
          { coefficient: 1, factors: ["l2", "r1"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 78" {
  let a = source(["k", "v"], [["0", "B"], ["0", "B"], ["1", "A"]], [
    "l0", "l1", "l2",
  ]).unwrap()
  let b = source(
    ["k", "w"],
    [["2", "X"], ["0", "Y"], ["2", "Y"], ["2", "Y"], ["0", "X"]],
    ["r0", "r1", "r2", "r3", "r4"],
  ).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], [
    {
      cells: ["B", "X"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r4"], },
          { coefficient: 1, factors: ["l1", "r4"], },
        ],
      },
    },
    {
      cells: ["B", "Y"],
      annotation: {
        terms: [
          { coefficient: 1, factors: ["l0", "r1"], },
          { coefficient: 1, factors: ["l1", "r1"], },
        ],
      },
    },
  ]).unwrap()
  assert_true(actual == expected)
}

///|
test "oracle raw derivation case 79" {
  let a = source(["k", "v"], [["2", "B"]], ["l0"]).unwrap()
  let b = source(["k", "w"], [["0", "X"], ["0", "X"]], ["r0", "r1"]).unwrap()
  let actual = project(natural_join(a, b).unwrap(), ["v", "w"]).unwrap()
  let expected = relation(["v", "w"], []).unwrap()
  assert_true(actual == expected)
}
