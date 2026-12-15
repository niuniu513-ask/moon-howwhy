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
/// 旧枚举基线负载：16 个 token、256 项，交给编译式概率引擎作回归对照。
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

///|
/// 4096 个互不相交的单位子句：>16 token、4096 项规模，先按独立分量拆开。
fn bench_unit_polynomial(n : Int32) -> @moon-howwhy.Polynomial {
  @moon-howwhy.polynomial(
    Array::makei(n, i => @moon-howwhy.Term::{
      coefficient: 1,
      factors: ["u" + i.to_string()],
    }),
  ).unwrap()
}

///|
fn bench_unit_weights(n : Int32) -> Map[String, Double] {
  let weights : Map[String, Double] = Map([])
  for i = 0; i < n; i = i + 1 {
    weights["u" + i.to_string()] = 1.0 / (i + 2).to_double()
  }
  weights
}

///|
test "bench probability 4096 independent unit clauses" (it : @bench.T) {
  let p = bench_unit_polynomial(4096)
  let weights = bench_unit_weights(4096)
  it.bench(fn() { it.keep(@moon-howwhy.probability(p, weights).unwrap()) })
}

///|
/// 20 组互不相交的两因子子句（40 个 token），概率有闭式但旧枚举无法处理。
fn bench_pair_polynomial(
  m : Int32,
) -> (@moon-howwhy.Polynomial, Map[String, Double]) {
  let terms : Array[@moon-howwhy.Term] = []
  let weights : Map[String, Double] = Map([])
  for i = 0; i < m; i = i + 1 {
    let a = "a" + i.to_string()
    let b = "b" + i.to_string()
    terms.push({ coefficient: 2, factors: [a, b, a], })
    weights[a] = 0.2 + (i % 3).to_double() * 0.3
    weights[b] = 0.4 + (i % 2).to_double() * 0.2
  }
  (@moon-howwhy.polynomial(terms).unwrap(), weights)
}

///|
test "bench probability 40-token disjoint pairs" (it : @bench.T) {
  let (p, weights) = bench_pair_polynomial(20)
  it.bench(fn() { it.keep(@moon-howwhy.probability(p, weights).unwrap()) })
}
