///|
fn go_module(code : String) -> String {
  let ts = tokenize(code)
  for i, _ in ts {
    if at(ts, i) != "module" {
      continue
    }
    let mut name = ""
    for j in (i + 1)..<ts.length() {
      if ts[j].line != ts[i].line {
        break
      }
      name += ts[j].value
    }
    return name
  }
  ""
}

///|
/// Find the nearest enclosing module. A nested go.mod starts a new namespace.
fn go_root(modules : Map[String, String], dir : String) -> String? {
  let mut root = dir
  while !modules.contains(root) {
    if root == "" {
      return None
    }
    root = dirname(root)
  }
  Some(root)
}

///|
fn go_declarations(
  ts : Array[Token],
) -> (String, Array[Symbol], Array[(String, Int32)]) {
  let mut pkg = ""
  let symbols : Array[Symbol] = []
  let imports = []
  let mut depth = 0
  for i, t in ts {
    let role = at(ts, i)
    if role == "{" {
      depth += 1
      continue
    }
    if role == "}" {
      depth -= 1
      continue
    }
    if depth != 0 {
      continue
    }
    let mut j = i + 1
    match role {
      "package" => pkg = at(ts, j)
      "import" => {
        let block = at(ts, j) == "("
        if block {
          j += 1
        }
        while j < ts.length() &&
              at(ts, j) != ")" &&
              (block || ts[j].line == t.line) {
          if ts[j].quoted {
            imports.push((ts[j].value, ts[j].line))
            if !block {
              break
            }
          }
          j += 1
        }
      }
      "func" => {
        let receiver = at(ts, j) == "("
        if receiver {
          while j < ts.length() && at(ts, j) != ")" {
            j += 1
          }
          j += 1
        }
        if identifier(at(ts, j)) && ["(", "["].contains(at(ts, j + 1)) {
          symbols.push({
            name: at(ts, j),
            role: if receiver {
              "方法"
            } else {
              "func"
            },
            line: t.line,
          })
        }
      }
      "type" | "var" | "const" =>
        if identifier(at(ts, j)) {
          symbols.push({ name: at(ts, j), role, line: t.line, })
        }
      _ => ()
    }
  }
  (pkg, symbols, imports)
}

///|
fn analyze_go(files : Map[String, String]) -> Graph {
  let g = Graph::new()
  let modules : Map[String, String] = Map([])
  let packages : Map[String, Array[String]] = Map([])
  let declarations : Map[(String, String, String), String] = Map([])
  let imports : Map[String, Array[(String, Int32)]] = Map([])
  for path, code in files {
    if basename(path) == "go.mod" {
      modules[dirname(path)] = go_module(code)
    }
  }
  for path, code in files {
    let dir = dirname(path)
    if basename(path) == "go.mod" {
      g.add(path, "package", "Go", code)
      g.nodes[g.index[path]].notes.push(modules[dir])
      continue
    }
    if extension(path) != "go" {
      continue
    }
    let (pkg, syms, specs) = go_declarations(tokenize(code))
    let kind = if path.has_suffix("_test.go") {
      "test"
    } else if pkg == "main" &&
      syms.any(s => s.role == "func" && s.name == "main") {
      "entry"
    } else {
      "module"
    }
    g.add(path, kind, "Go", code)
    let node = g.nodes[g.index[path]]
    node.notes.push(pkg)
    node.symbols.push_iter(syms.iter())
    imports[path] = specs
    if kind != "test" {
      for sym in syms {
        if sym.role == "方法" || ["_", "init"].contains(sym.name) {
          continue
        }
        let key = (dir, pkg, sym.name)
        declarations[key] = if declarations.contains(key) { "" } else { path }
      }
      if go_root(modules, dir) is Some(root) && modules[root] != "" {
        let spec = resolve(modules[root], dir[root.length():].to_owned()).unwrap_or(
          "",
        )
        packages.get_or_init(spec, fn() { [] }).push(path)
      }
    }
  }
  for node in g.nodes {
    if node.kind == "package" {
      continue
    }
    let dir = dirname(node.path)
    if go_root(modules, dir) is Some(root) {
      let manifest = resolve(root, "go.mod").unwrap_or("go.mod")
      g.connect(g.nodes[g.index[manifest]], node.path, "包含文件", 1)
    }
    for spec in imports[node.path] {
      if packages.get(spec.0) is Some(paths) {
        for path in paths {
          g.connect(node, path, "导入包", spec.1)
        }
      } else if !node.external.contains(spec.0) {
        node.external.push(spec.0)
      }
    }
    let ts = tokenize(files[node.path])
    for i, t in ts {
      if t.quoted || at(ts, i - 1) == "." {
        continue
      }
      if declarations.get((dir, node.notes[0], t.value)) is Some(path) &&
        path != "" {
        g.connect(node, path, "同包引用", t.line)
      }
    }
  }
  g
}
