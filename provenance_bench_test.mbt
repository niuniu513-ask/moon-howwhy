///|
/// 基准负载构造：固定种子，避免随机数让不同运行的输入规模漂移。
fn bench_tokens(n : Int32) -> Array[String] {
  Array::makei(n, i => "t" + i.to_string())
}

///|
fn bench_polynomial(terms : Int32, tokens : Int32) -> @moon-howwhy.Polynomial {
  let names = bench_tokens(tokens)
  let built = Array::makei(terms, i => {
    let a = names[i % tokens]
    let b = names[(i * 7 + 3) % tokens]
    let factors = if i % 3 == 0 { [a, b] } else { [a] }
    @moon-howwhy.Term::{ coefficient: i % 5 + 1, factors, }
  })
  @moon-howwhy.polynomial(built).unwrap()
}

///|
fn bench_weights(tokens : Int32) -> Map[String, Double] {
  let weights : Map[String, Double] = Map([])
  for i, name in bench_tokens(tokens) {
    weights[name] = 0.5 + (i % 4).to_double() * 0.1
  }
  weights
}

///|
fn bench_relation(
  rows : Int32,
  tag : String,
  column : String,
) -> @moon-howwhy.Relation {
  let data = Array::makei(rows, i => {
    ["k" + (i % 8).to_string(), tag + i.to_string()]
  })
  @moon-howwhy.source(
    ["key", column],
    data,
    Array::makei(rows, i => "r" + i.to_string()),
  ).unwrap()
}

///|
/// 最常用的路径：4096 项多项式在 16 个 token 上求值。
test "bench evaluate 4096 terms x 16 tokens" (it : @bench.T) {
  let p = bench_polynomial(4096, 16)
  let weights = bench_weights(16)
  it.bench(fn() { it.keep(@moon-howwhy.evaluate(p, weights).unwrap()) })
}

///|
/// 可能世界展开：16 个 token 的 65536 个世界，叠 256 项多项式。
test "bench probability 256 terms x 16 tokens" (it : @bench.T) {
  let p = bench_polynomial(256, 16)
  let weights = bench_weights(16)
  it.bench(fn() { it.keep(@moon-howwhy.probability(p, weights).unwrap()) })
}

///|
/// 解释枚举：多因子项让 witnesses 逼近 4096 上限。
test "bench witnesses 2048 terms x 32 tokens" (it : @bench.T) {
  let p = bench_polynomial(2048, 32)
  it.bench(fn() { it.keep(@moon-howwhy.witnesses(p).unwrap().length()) })
}

///|
/// 最短解释：需要扫描全部推导并逐对比长度。
test "bench smallest_witness 2048 terms x 32 tokens" (it : @bench.T) {
  let p = bench_polynomial(2048, 32)
  it.bench(fn() { it.keep(@moon-howwhy.smallest_witness(p).unwrap()) })
}

///|
/// 影响排序：64 行 × 64 行自然连接，铺满 4096 个连接对。
test "bench natural_join 64 x 64 rows" (it : @bench.T) {
  let left = bench_relation(64, "L", "left_payload")
  let right = bench_relation(64, "R", "right_payload")
  it.bench(fn() { it.keep(@moon-howwhy.natural_join(left, right).unwrap()) })
}

///|
/// 排名聚合：连接结果逐行展开多项式再累加。
test "bench relation_impacts on 4096-pair join" (it : @bench.T) {
  let left = bench_relation(64, "L", "left_payload")
  let right = bench_relation(64, "R", "right_payload")
  let joined = @moon-howwhy.natural_join(left, right).unwrap()
  it.bench(fn() { it.keep(@moon-howwhy.relation_impacts(joined).unwrap()) })
}
