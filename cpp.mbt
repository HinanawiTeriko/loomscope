///|
/// Quoted includes search the source directory first. Without a compiler
/// database, try conventional include roots from nearest to outermost.
fn cpp_include(
  g : Graph,
  node : Node,
  spec : String,
  quoted : Bool,
  line : Int32,
) -> Unit {
  let mut dir = dirname(node.path)
  let roots = if quoted { [dir] } else { [] }
  while !spec.has_prefix("../") {
    roots.push(resolve(dir, "include").unwrap_or(""))
    if dir == "" {
      break
    }
    dir = dirname(dir)
  }
  roots.push("")
  for root in roots {
    if resolve(root, spec) is Some(path) && g.index.contains(path) {
      g.connect(node, path, "包含", line)
      return
    }
  }
  if spec != "" && !node.external.contains(spec) {
    node.external.push(spec)
  }
}

///|
fn cpp_directive(g : Graph, node : Node, ts : Array[Token], i : Int32) -> Int32 {
  let line = ts[i].line
  let mut end = i + 1
  while end < ts.length() && ts[end].line == line {
    end += 1
  }
  if end <= i + 2 {
    return end
  }
  match at(ts, i + 1) {
    "define" => node.symbol(at(ts, i + 2), "宏", line)
    "include" =>
      if literal(ts, i + 2) is Some(path) {
        cpp_include(g, node, path, true, line)
      } else if at(ts, i + 2) == "<" {
        let name = StringBuilder()
        for j in (i + 3)..<end {
          if at(ts, j) == ">" {
            cpp_include(g, node, name.to_string(), false, line)
            break
          }
          name.write_string(at(ts, j))
        }
      }
    _ => ()
  }
  end
}

///|
/// Require a declaration-like prefix and a body or prototype terminator.
/// Reject calls in initializers, return expressions and control flow.
fn cpp_function(ts : Array[Token], i : Int32) -> Bool {
  if at(ts, i + 1) != "(" || !identifier(at(ts, i)) {
    return false
  }
  let mut begin = i
  while at(ts, begin - 1) == ":" &&
        at(ts, begin - 2) == ":" &&
        identifier(at(ts, begin - 3)) {
    begin -= 3
  }
  let prev = at(ts, begin - 1)
  if [
      "return", "if", "for", "while", "switch", "catch", "sizeof", "new", "delete",
      "throw", "alignof", "decltype", "noexcept", "static_assert", "else", "case",
    ].contains(at(ts, i)) ||
    ["return", "throw", "new", "delete", "case", "else"].contains(prev) {
    return false
  }
  if !(identifier(prev) ||
    (["*", "&", ">"].contains(prev) && at(ts, begin - 2) != "-")) {
    return false
  }
  let mut depth = 1
  let mut j = i + 2
  while j < ts.length() && depth > 0 {
    match at(ts, j) {
      "(" => depth += 1
      ")" => depth -= 1
      ";" | "{" => return false
      _ => ()
    }
    j += 1
  }
  while ["const", "noexcept", "override", "final", "&"].contains(at(ts, j)) {
    j += 1
  }
  ["{", ";", "="].contains(at(ts, j))
}

///|
fn analyze_cpp(files : Map[String, String]) -> Graph {
  let g = Graph::new()
  for path, code in files {
    if profile_for(path) != "cpp" {
      continue
    }
    let ext = extension(path)
    let lang = match ext {
      "h" => "C / C++"
      "c" => if path.has_suffix(".C") { "C++" } else { "C" }
      _ => "C++"
    }
    let kind = if ["h", "hh", "hpp", "hxx", "inl", "ipp"].contains(ext) {
      "header"
    } else if ("/" + path).contains("/tests/") ||
      basename(path).has_prefix("test_") ||
      path.contains("_test.") {
      "test"
    } else {
      "module"
    }
    g.add(path, kind, lang, code)
  }
  for id, node in g.nodes {
    let ts = tokenize(files[node.path])
    let mut i = 0
    while i < ts.length() {
      let word = at(ts, i)
      let name = at(ts, i + 1)
      let line = ts[i].line
      match word {
        "#" =>
          if i == 0 || ts[i - 1].line != line {
            i = cpp_directive(g, node, ts, i)
            continue
          }
        "namespace" =>
          if identifier(name) && !node.notes.contains(name) {
            node.notes.push(name)
          }
        "class" | "struct" | "enum" | "union" =>
          if identifier(name) &&
            !["class", "struct"].contains(name) &&
            at(ts, i - 1) != "<" {
            node.symbol(
              name,
              if at(ts, i - 1) == "enum" {
                "enum"
              } else {
                word
              },
              line,
            )
          }
        "using" =>
          if at(ts, i + 2) == "=" {
            node.symbol(name, "类型别名", line)
          }
        _ =>
          if cpp_function(ts, i) {
            node.symbol(word, "函数", line)
            if word == "main" && node.kind == "module" {
              g.nodes[id] = { ..node, kind: "entry", }
            }
          }
      }
      i += 1
    }
  }
  g
}
