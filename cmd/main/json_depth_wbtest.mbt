///|
test "dataset manifest JSON nesting limit counts only unquoted delimiters" {
  check_manifest_depth("[[[[[[[[]]]]]]]]")
  assert_true(
    try {
      check_manifest_depth("[[[[[[[[[]]]]]]]]]")
      false
    } catch {
      _ => true
    },
  )
  check_manifest_depth("{\"default\":\"\\\"[[[[[[[[[[\",\"named\":{}}")
}
