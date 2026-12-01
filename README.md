# MoonSparql

MoonSparql is a bounded, in-process RDF query engine written in MoonBit.
It extends existing RDF IO libraries with query execution: joins, optional facts,
aggregates and paths return bindings or a derived graph.

The compatibility target is the complete [W3C SPARQL 1.1 Query Language](https://www.w3.org/TR/sparql11-query/). See [delivery scope and remaining gaps](docs/QUERY_COMPATIBILITY.md).

Install `yyyt0807/moonsparql@0.3.0` from Mooncakes. The source is maintained at
[yyyt0807/MoonSparql](https://github.com/yyyt0807/MoonSparql).
Repository owner and maintenance commit identity: `yyyt0807`.

```sh
moon add yyyt0807/moonsparql@0.3.0
```

## Run

Build from source with the MoonBit compiler/core pair `1.0.0-rc1+3c0520448`
and a C compiler for the Native CLI. On Windows, install MSVC Build Tools.
See [MoonTTL linker compatibility](docs/QUERY_COMPATIBILITY.md#moonttl-linker-compatibility).

```sh
moon update
moon check --target all --deny-warn
moon build --target all --deny-warn
moon test --target all --deny-warn
moon run examples/asset_inventory --target native
moon run examples/catalog_discovery --target native
moon run examples/research_summary --target native
moon run examples/scale --target native --release
moon run cmd/main --target native -- examples/data/catalog.ttl examples/data/catalog.rq json
```

CI pins the official compiler/core pair `1.0.0-rc1+3c0520448` on
Ubuntu and Windows. For independent common-profile verification after building
the Native CLI:

```sh
python -m venv .venv
# Activate the environment; on Windows use .venv/Scripts/python.exe.
python -m pip install -r scripts/requirements-interop.txt
python scripts/compare_rdflib.py _build/native/debug/build/cmd/main/main.exe
```

The 15 RDFLib comparisons cover shared semantics only; they do not certify
the full SPARQL standard. Python is a development oracle, not a runtime
requirement. `scripts/verify_repository.py` checks real source/history and
excludes private contest material from tracked paths and package ZIPs.

## Library use

Import the module in the consuming package's `moon.pkg`:

```text
import { "yyyt0807/moonsparql" @q, }
```

```moonbit
let data = @q.Dataset::from_turtle(
  "<urn:item> <urn:owner> \"Alice\" .",
)
let query = @q.prepare("SELECT ?owner {<urn:item> <urn:owner> ?owner}")
let result = query.execute(data)
assert_eq(result.rows()[0].get("owner").unwrap().lexical(), "Alice")
println(result.to_json())
```

Programmatic datasets use `iri`, `blank`, `literal`, `typed_literal`,
`language_literal`, `quad` and `Dataset::from_quads`. Named graphs are
available through that API. Datasets copy input collections and return copies;
bindings expose lookup and variable names without mutable internal maps.

## Three complete applications

- Asset impact: join ownership facts with transitive dependencies, retaining
  assets whose optional owner is missing. This supports inventories, software
  catalogs, equipment maintenance and change planning.
- Metadata discovery: combine catalog topic and publisher facts with VALUES
  restrictions. This supports datasets, documents, product catalogs and
  institutional metadata.
- Research summaries: group observations by site, calculate exact SUM/AVG,
  filter groups and construct a derived RDF view. This supports research,
  public data and reusable analytical metadata.

Each example contains assertions for its outputs. The 10,000-fact scale example
verifies indexed lookup work and an exact aggregate, without claiming a timing
advantage over another engine.

## Query features in 0.3.0

- `DESCRIBE` exports a resource description as RDF quads or N-Triples.
- `MD5`, `SHA1`, `SHA256`, `SHA384` and `SHA512` generate UTF-8 content fingerprints within queries.
- `SELECT REDUCED` suppresses adjacent equal projected bindings before slicing.

```sh
moon run examples/query_standard --target wasm-gc --deny-warn
```

## Query compatibility baseline in 0.2.0

MoonSparql supports SELECT subqueries, EXISTS and NOT EXISTS,
negated property sets, GROUP_CONCAT, GROUP BY aliases, trailing VALUES, and
local FROM and FROM NAMED datasets. Extended string and date-time builtins and
selected datatype casts are documented with their limits in the
[query profile](docs/PROFILE.md).

The pinned W3C suite runs 236 query evaluations. The release checks show 219 passes
and 17 documented unsupported-function cases. Coverage and reproduction
commands appear in the [query profile](docs/PROFILE.md).

Three interfaces support integration in this release.

- `Dataset::from_documents` assembles independent RDF sources with named and
  empty graph support. The Native CLI accepts the same catalogue with
  `--dataset DATA.json QUERY.rq json|tsv|rdf`.
- `PreparedQuery::profile` and CLI `--inspect QUERY.rq` expose static
  projection, data-source IRIs and subquery, existence, path and aggregate
  counts for validation tools and local catalogues.
- `CONSTRUCT WHERE` exports the matched RDF subgraph for catalogue snapshots,
  metadata exchange and downstream graph processing.

```sh
moon run examples/compatibility --target native --deny-warn
moon run cmd/main --target native -- --inspect examples/data/catalog.rq
python scripts/check_w3c.py _build/native/debug/build/cmd/main/main.exe --fetch
```

The example joins a release catalogue with an advisory graph, aggregates the
eligible versions and exports a version subgraph.

## Ecosystem integration and sources

MoonTTL provides RDF parsing and materialization. MoonSHACL validates RDF
contracts and JSON-LD supplies linked-data interchange. MoonSparql adds query
execution over RDF datasets; it does not replace those packages. The dated
topic-search evidence and contest materials are stored outside public Git.

Apache-2.0. Dependency sources, AI assistance and original fixture provenance
are recorded in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
Architecture and costs: [docs/architecture.md](docs/architecture.md).


## 十一月新增功能

**精确前置条件的原子数据补丁**（`Dataset::apply_patch`）；**SELECT结果多重集变化分析**（`QueryResult::binding_delta`）。详见[功能、用途和边界](docs/NOVEMBER_FEATURES.md)，运行 `moon run examples/november --target native --deny-warn`。这些功能纳入 0.1.0 首次公开发布。


## RDF 数据集与结果合并

新增 **独立空白节点作用域的 RDF 合并**、**按列对齐的 SELECT 袋并集**，用途、限制和复杂度见 [功能文档](docs/EXPANSION_20261106.md)。
从本仓库源码运行 `moon run examples/expansion --target native --deny-warn`。
这两项 API 自 0.2.0 起可用。

## SPARQL 执行级时钟 NOW() (Unreleased)

`PreparedQuery::execute(data, now=Some(lexical))` 接收带时区的 `xsd:dateTime`，同一执行中的行和子查询共用一个值。CLI 支持末尾参数 `--now 2026-11-16T08:30:00Z`。省略时钟时 NOW() 求值出错。固定 W3C 清单通过数由 229 提升为 230（共 236 项）。

## November additions

Queries may now evaluate `RAND()`, `UUID()`, `STRUUID()`, `BNODE()` and `BNODE(string)`. Library callers can supply `entropy` as a function returning a fresh 64-bit word. The Native CLI uses platform entropy when available. UUID functions output version-4 identifiers and reject repeated identifiers within an execution. Blank nodes allocated during one execution are distinct from one another and from the active dataset's blank nodes. REGEX and REPLACE accept bounded counted repetition on single atoms. The selected W3C Query Evaluation suite now passes all 236 cases. Query-side `SERVICE` remains a compatibility milestone.

## 本期交付复核

字符串 BNODE 在同一解内重用同标签空白节点，重复解仍各自分配。四个后端各通过 96 项测试，八个示例、固定 W3C 清单的 236 项求值和 RDFLib 的 15 项对照均通过。完整 SPARQL 1.1 Query 范围继续按 [兼容性文档](docs/QUERY_COMPATIBILITY.md) 跟踪。

## 验收复核（2026-11-30）

本次补入查询图模式的空白节点标签，以隐藏变量表达其存在性匹配，同一基本图模式共享标签，跨基本图模式复用返回语法错误。标签参与匹配而不进入 SELECT *，模板标签保留原作用域。四后端各通过 103 项测试，固定 W3C 所选 236 项和 19 项 RDFLib 对照通过。0.3.0 发行基线仍可安装运行，以上增量位于主分支。SERVICE 和其余完整语言验收继续按兼容路线跟踪。

## 工具链复核（2026-12-01）

源码与 CI 固定 compiler/Core 为 1.0.0-rc1+3c0520448，CLI 与运行器为 0.1.20261126。Native、JS、Wasm、Wasm-GC 各通过 103 项测试，严格检查、构建、示例、格式、API 和打包检查通过。迁移大整数解析 API，保留数据清单的 8 层 JSON 限制。Native 另有 1 项 CLI 深度回归。19 项 RDFLib 与固定清单 236 项 W3C 求值全部通过。 当前源码与既有发行版本的差异继续按上面的交付说明跟踪。
