///|
fn Budget::fresh_query_blank(
  self : Budget,
  data : Dataset,
) -> Term raise QueryError {
  while true {
    self.tick()
    if self.blank_serial == 2147483647 {
      raise Resource("query blank node labels")
    }
    let node = blank("ms_query_" + self.blank_serial.to_string())
    self.blank_serial += 1
    let key = node.key()
    if !data.subjects.contains(key) && !data.objects.contains(key) {
      return node
    }
  } nobreak {
    raise Resource("query blank node labels")
  }
}

///|
fn EvalContext::query_blank(
  self : EvalContext,
  args : Array[Expr],
) -> Term raise QueryError {
  if args.is_empty() {
    return self.budget.fresh_query_blank(self.active.data)
  }
  let label = args[0].eval(self)
  if label.kind != LiteralKind ||
    label.language is Some(_) ||
    label.datatype != xsd_namespace() + "string" {
    raise Evaluation("BNODE requires a simple or xsd:string literal")
  }
  let labels = match self.row.blank_scope {
    Some(labels) => labels
    None => {
      let labels = Map([])
      self.row.blank_scope = Some(labels)
      labels
    }
  }
  if labels.get(label.lexical) is Some(node) {
    return node
  }
  let node = self.budget.fresh_query_blank(self.active.data)
  labels[label.lexical] = node
  node
}
