///|
/// Both foo.rs and foo/mod.rs own submodules under the foo/ directory.
fn rust_dir(path : String) -> String {
  match basename(path) {
    "main.rs" | "lib.rs" | "mod.rs" => dirname(path)
    _ => path.strip_suffix(".rs").unwrap_or(path[:]).to_owned()
  }
}

///|
fn rust_file(g : Graph, dir : String) -> String? {
  for file in [dir + ".rs", dir + "/mod.rs"] {
    if g.index.contains(file) {
      return Some(file)
    }
  }
  None
}

///|
fn rust_root(g : Graph, path : String) -> String {
  let mut dir = dirname(path)
  while dir != "" {
    if g.index.contains(dir + "/lib.rs") ||
      g.index.contains(dir + "/main.rs") ||
      basename(dir) == "src" {
      break
    }
    dir = dirname(dir)
  }
  dir
}

///|
/// Resolve the longest local module prefix. A trailing item name is
/// normally a function or a type, not a file.
fn rust_use(
  g : Graph,
  node : Node,
  parts : Array[String],
  line : Int32,
) -> Unit {
  if parts.is_empty() {
    return
  }
  let root = rust_root(g, node.path)
  let mut dir = root
  let mut start = 0
  match parts[0] {
    "crate" => start = 1
    "self" => {
      dir = rust_dir(node.path)
      start = 1
    }
    "super" => {
      dir = rust_dir(node.path)
      while parts.get(start) == Some("super") && dir != root {
        dir = dirname(dir)
        start += 1
      }
    }
    _ => ()
  }
  let parent = dir
  let mut target : String? = None
  for i in start..<parts.length() {
    let part = parts[i]
    if part == "self" || part == "*" {
      break
    }
    dir = resolve(dir, part).unwrap_or("")
    if rust_file(g, dir) is Some(path) {
      target = Some(path)
    }
  }
  if target is Some(path) {
    g.connect(node, path, "使用模块", line)
    return
  }
  // A direct item import can refer to the parent file itself. Check
  // declarations before falling back, so missing modules stay unresolved.
  if start > 0 && parts.length() == start + 1 {
    let owners = if parent == root {
      ["lib.rs", "main.rs"].map(file => resolve(root, file).unwrap_or(""))
    } else {
      [rust_file(g, parent).unwrap_or("")]
    }
    for path in owners {
      if g.index.get(path) is Some(id) &&
        (
          parts[start] == "*" ||
          g.nodes[id].symbols.any(s => s.name == parts[start])
        ) {
        g.connect(node, path, "使用模块", line)
        return
      }
    }
  }
  let missing = parts.join("::")
  if !node.external.contains(missing) {
    node.external.push(missing)
  }
}

///|
/// Flatten grouped use trees while retaining the current path prefix.
fn rust_imports(
  g : Graph,
  node : Node,
  ts : Array[Token],
  start : Int32,
) -> Int32 {
  let parts : Array[String] = []
  let levels : Array[Int32] = []
  let mut i = start
  while i < ts.length() {
    let word = at(ts, i)
    match word {
      "{" => levels.push(parts.length())
      "," | "}" | ";" => {
        let base = levels.last().unwrap_or(0)
        if parts.length() > base && at(ts, i - 1) != "}" {
          rust_use(g, node, parts, ts[start - 1].line)
        }
        while parts.length() > base {
          ignore(parts.pop())
        }
        if word == ";" {
          break
        }
        if word == "}" {
          ignore(levels.pop())
        }
      }
      "as" => i += 1
      _ => if identifier(word) || word == "*" { parts.push(word) }
    }
    i += 1
  }
  i
}

///|
fn analyze_rust(files : Map[String, String]) -> Graph {
  let g = Graph::new()
  for path, code in files {
    if extension(path) != "rs" {
      continue
    }
    let kind = if ("/" + path).contains("/tests/") ||
      path.has_suffix("_test.rs") {
      "test"
    } else {
      match basename(path) {
        "main.rs" | "lib.rs" => "entry"
        "mod.rs" => "package"
        _ => "module"
      }
    }
    g.add(path, kind, "Rust", code)
  }
  for node in g.nodes {
    let ts = tokenize(files[node.path], rust=true)
    let dir = rust_dir(node.path)
    let root = rust_root(g, node.path)
    node.notes.push(
      if dir == root {
        "crate"
      } else {
        "crate::" +
        dir[root.length():]
        .trim_start(chars="/")
        .replace_all(old="/", new="::")
        .to_owned()
      },
    )
    for i, _ in ts {
      let role = at(ts, i)
      let name = at(ts, i + 1)
      match role {
        "mod"
        | "fn"
        | "struct"
        | "enum"
        | "type"
        | "trait"
        | "const"
        | "static"
        | "union" =>
          if identifier(name) && name != "fn" {
            node.symbol(name, role, ts[i].line)
            if role == "mod" && at(ts, i + 2) == ";" {
              let sub = resolve(dir, name).unwrap_or("")
              if rust_file(g, sub) is Some(path) {
                g.connect(node, path, "声明模块", ts[i].line)
              } else {
                node.external.push("mod " + name)
              }
            }
          }
        _ => ()
      }
    }
  }
  for node in g.nodes {
    let ts = tokenize(files[node.path], rust=true)
    let mut i = 0
    while i < ts.length() {
      if at(ts, i) == "use" {
        i = rust_imports(g, node, ts, i + 1)
      }
      i += 1
    }
  }
  g
}
