///|
test "query blank labels bind existential nodes and stay out of SELECT star" {
  let data = Dataset::from_turtle(
    "<urn:a> <urn:p> 'a' ; <urn:q> 1 . <urn:b> <urn:p> 'b' .",
  )
  let result = prepare("SELECT * { _:same <urn:p> ?label . _:same <urn:q> ?n }").execute(
    data,
  )
  assert_eq(result.variables().length(), 2)
  assert_true(result.variables().contains("label"))
  assert_true(result.variables().contains("n"))
  assert_eq(result.rows().length(), 1)
  assert_eq(result.rows()[0].get("label"), Some(literal("a")))
  assert_eq(result.rows()[0].length(), 2)
}

///|
test "query blank labels do not name dataset blank nodes and preserve multiplicity" {
  let data = Dataset::from_quads([
    quad(blank("x"), iri("urn:p"), literal("same")),
    quad(iri("urn:other"), iri("urn:p"), literal("same")),
  ])
  let result = prepare("SELECT ?v { _:x <urn:p> ?v }").execute(data)
  assert_eq(result.rows().length(), 2)
  assert_eq(
    prepare("SELECT DISTINCT ?v { _:x <urn:p> ?v }")
    .execute(data)
    .rows()
    .length(),
    1,
  )
}

///|
test "blank labels cannot cross graph pattern boundaries" {
  for
    query in [
      "ASK { _:x <urn:p> ?o OPTIONAL { _:x <urn:q> ?v } }", "ASK { { _:x <urn:p> ?o } UNION { _:x <urn:q> ?v } }",
      "ASK { _:x <urn:p> ?o BIND(1 AS ?n) _:x <urn:q> ?v }", "ASK { _:x <urn:p> ?o VALUES ?n { 1 } _:x <urn:q> ?v }",
      "ASK { _:x <urn:p> ?o GRAPH ?g { _:x <urn:q> ?v } }", "ASK { _:x <urn:p> ?o FILTER EXISTS { _:x <urn:q> ?v } }",
      "ASK { _:x <urn:p> ?o { SELECT ?v { _:x <urn:q> ?v } } }",
    ] {
    assert_true(rejects(() => prepare(query)), msg=query)
  }
}

///|
test "FILTER preserves one basic graph pattern while distinct labels stay independent" {
  let data = Dataset::from_turtle(
    "<urn:a> <urn:p> 'a' ; <urn:q> 1 . <urn:b> <urn:p> 'b' .",
  )
  let query = prepare(
    "SELECT ?label { _:x <urn:p> ?label FILTER(?label = 'a') _:x <urn:q> ?n }",
  )
  assert_eq(query.execute(data).rows().length(), 1)
  let independent = prepare(
    "SELECT ?a ?b { _:x <urn:p> ?a OPTIONAL { _:y <urn:p> ?b } }",
  )
  assert_eq(independent.execute(data).rows().length(), 4)
}

///|
test "blank labels inside collections work and template labels keep their own role" {
  let cell = blank("cell")
  let data = Dataset::from_quads([
    quad(iri("urn:a"), iri("urn:list"), cell),
    quad(cell, iri(rdf_namespace() + "first"), iri("urn:x")),
    quad(cell, iri(rdf_namespace() + "rest"), iri(rdf_namespace() + "nil")),
    quad(iri("urn:x"), iri("urn:name"), literal("ok")),
  ])
  assert_true(
    prepare(
      "ASK { <urn:a> <urn:list> (_:element) . _:element <urn:name> 'ok' }",
    )
    .execute(data)
    .answer() ==
    Some(true),
  )
}

///|
test "template labels retain their role independently of query labels" {
  let data = Dataset::from_turtle("<urn:x> <urn:name> 'ok' .")
  let result = prepare(
    "CONSTRUCT { _:x <urn:out> ?o } WHERE { _:x <urn:name> ?o }",
  ).execute(data)
  assert_eq(result.graph().length(), 1)
  assert_eq(result.graph()[0].subject.kind, BlankKind)
}

///|
test "blank labels reject malformed spelling and non-pattern contexts" {
  for
    query in [
      "ASK { _: <urn:p> ?o }", "ASK { _:-bad <urn:p> ?o }", "ASK { _::bad <urn:p> ?o }",
      "ASK { ?s _:bad ?o }", "ASK { GRAPH _:bad { ?s ?p ?o } }", "SELECT (_:x AS ?o) {}",
      "SELECT ?x { VALUES ?x { _:bad } }",
    ] {
    assert_true(rejects(() => prepare(query)), msg=query)
  }
}
