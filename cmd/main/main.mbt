///|
async fn read_input(file : String, limits : @q.Limits) -> String {
  if @fs.file_size(file[:]) > limits.max_query_chars.to_int64() {
    raise Failure("input file exceeds CLI byte budget")
  }
  @fs.read_file(file[:]).text()
}

///|
fn manifest_string(fields : Map[String, Json], key : String) -> String? raise {
  match fields.get(key) {
    None => None
    Some(Json::String(value)) => Some(value)
    _ => raise Failure("dataset field must be a string: " + key)
  }
}

///|
fn manifest_documents(
  fields : Map[String, Json],
  key : String,
) -> Array[(@q.Term, String)] raise {
  match fields.get(key) {
    None => []
    Some(Json::Object(documents)) => {
      let output = []
      for name, entry in documents {
        match entry {
          Json::String(source) => output.push((@q.iri(name), source))
          _ => raise Failure("dataset document must be Turtle text")
        }
      }
      output
    }
    _ => raise Failure("dataset field must be an IRI to Turtle object: " + key)
  }
}

///|
fn manifest_query(
  source : String,
  query : String,
  limits : @q.Limits,
) -> (@q.PreparedQuery, @q.Dataset) raise {
  check_manifest_depth(source)
  guard @json.parse(source[:], reject_duplicate_keys=true)
    is Json::Object(fields) else {
    raise Failure("dataset manifest must be a JSON object")
  }
  for key in fields.keys() {
    if !["base", "default", "named", "sources"].contains(key) {
      raise Failure("unknown dataset field: " + key)
    }
  }
  let base_uri = manifest_string(fields, "base")
  let default_graph = manifest_string(fields, "default").unwrap_or("")
  let named = manifest_documents(fields, "named")
  let catalog = manifest_documents(fields, "sources")
  let query = @q.prepare(query, limits~, base_uri?)
  let documents = if query.dataset_sources().is_empty() {
    named
  } else {
    named + catalog
  }
  (query, @q.Dataset::from_documents(default_graph, documents, limits~))
}

///|
// Reject oversized nesting before allocating JSON, including on Core versions
// where the parser no longer exposes a configurable depth argument.
fn check_manifest_depth(source : String) -> Unit raise {
  let mut depth = 0
  let mut quoted = false
  let mut escaped = false
  for c in source {
    if quoted {
      if escaped {
        escaped = false
      } else if c == '\\' {
        escaped = true
      } else if c == '"' {
        quoted = false
      }
    } else if c == '"' {
      quoted = true
    } else if c == '[' || c == '{' {
      depth += 1
      if depth > 8 {
        raise Failure("dataset manifest exceeds JSON nesting limit 8")
      }
    } else if c == ']' || c == '}' {
      depth -= 1
    }
  }
}

///|
async fn main {
  let args = @env.args()
  let now = if args.length() >= 3 && args[args.length() - 2] == "--now" {
    let time = args.pop().unwrap()
    ignore(args.pop())
    Some(time)
  } else {
    None
  }
  let limits = @q.Limits::default()
  if args.length() == 2 && args[1] == "version" {
    println("moonsparql 0.3.0")
    return
  }
  if args.length() == 3 && args[1] == "--inspect" {
    println(
      @q.prepare(read_input(args[2], limits), limits~).profile().to_json(),
    )
    return
  }
  let manifest = args.length() == 5 && args[1] == "--dataset"
  let shift = if manifest { 1 } else { 0 }
  if args.length() != 4 + shift ||
    !["json", "tsv", "rdf"].contains(args[3 + shift]) {
    raise Failure(
      "usage: moonsparql [--dataset] DATA QUERY.rq json|tsv|rdf [--now XSD_DATETIME] or --inspect QUERY.rq",
    )
  }
  let data_text = read_input(args[1 + shift], limits)
  let query_text = read_input(args[2 + shift], limits)
  let format = args[3 + shift]
  let (query, data) = if manifest {
    manifest_query(data_text, query_text, limits)
  } else {
    (
      @q.prepare(query_text, limits~),
      @q.Dataset::from_turtle(data_text, limits~),
    )
  }
  let graph_result = query.form() == "CONSTRUCT" || query.form() == "DESCRIBE"
  if graph_result != (format == "rdf") {
    raise Failure(
      "CONSTRUCT/DESCRIBE require rdf output; SELECT/ASK require json or tsv",
    )
  }
  let entropy = @env.rand(32).map(seed => {
    let random = @random.Rand::chacha8(seed~)
    () => random.uint64()
  })
  let result = query.execute(data, now~, entropy~)
  println(
    match format {
      "rdf" => result.to_ntriples()
      "tsv" => result.to_tsv()
      _ => result.to_json()
    },
  )
}
