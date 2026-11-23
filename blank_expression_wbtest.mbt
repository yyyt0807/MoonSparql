///|
test "BNODE makes distinct nodes and skips existing dataset labels" {
  let query = prepare(
    "SELECT (BNODE() AS ?a) (BNODE() AS ?b) { VALUES ?x { 1 2 } }",
  )
  let data = Dataset::from_quads([
    quad(blank("ms_query_0"), iri("urn:p"), literal("x")),
  ])
  let rows = query.execute(data).rows()
  assert_eq(rows[0].get("a"), Some(blank("ms_query_1")))
  assert_true(rows[0].get("a") != rows[0].get("b"))
  assert_true(rows[0].get("b") != rows[1].get("a"))
}

///|
test "labeled BNODE shares within a solution and keeps duplicate rows separate" {
  let query = prepare(
    "SELECT ?first (BNODE(?label) AS ?second) (BNODE(STRDT(?label, <http://www.w3.org/2001/XMLSchema#string>)) AS ?typed) (COALESCE(BNODE(3), 'error') AS ?invalid) { VALUES ?label { 'same' 'same' } BIND(BNODE(?label) AS ?first) }",
  )
  let rows = query.execute(Dataset::from_quads([])).rows()
  assert_eq(rows.length(), 2)
  for row in rows {
    assert_eq(row.get("first"), row.get("second"))
    assert_eq(row.get("first"), row.get("typed"))
    assert_eq(row.get("invalid"), Some(literal("error")))
  }
  assert_false(rows[0].get("first") == rows[1].get("first"))
}
