///|
fn moon_package(g : Graph, dir : String) -> String? {
  for file in ["moon.pkg", "moon.pkg.json"] {
    let path = resolve(dir, file).unwrap_or("")
    if g.index.contains(path) {
      return Some(path)
    }
  }
  None
}

///|
fn moon_setting(code : String, key : String) -> String? {
  let ts = tokenize(code)
  for i, token in ts {
    if token.value == key && [":", "="].contains(at(ts, i + 1)) {
      return literal(ts, i + 2)
    }
  }
  None
}

///|
fn moon_source(node : Node, code : String) -> Unit {
  let ts = tokenize(code)
  for i, token in ts {
    let role = at(ts, i)
    match role {
      "fn" | "struct" | "enum" | "trait" | "type" | "const" | "let" => {
        if role == "let" && at(ts, i - 1) != "pub" {
          continue
        }
        let mut j = i + 1
        if at(ts, j) == "[" {
          while j < ts.length() && at(ts, j) != "]" {
            j += 1
          }
          j += 1
        }
        if !identifier(at(ts, j)) {
          continue
        }
        let name = if at(ts, j + 1) == ":" && at(ts, j + 2) == ":" {
          at(ts, j) + "::" + at(ts, j + 3)
        } else {
          at(ts, j)
        }
        node.symbol(name, role, token.line)
      }
      "test" =>
        node.symbol(literal(ts, i + 1).unwrap_or("test"), role, token.line)
      _ => ()
    }
  }
}

///|
fn moon_imports(
  g : Graph,
  node : Node,
  code : String,
  packages : Map[String, String],
) -> Unit {
  let ts = tokenize(code)
  for i, token in ts {
    if !["import", "test-import", "wbtest-import"].contains(token.value) {
      continue
    }
    let mut j = i + 1
    if at(ts, j) == ":" {
      j += 1
    }
    if !["[", "{"].contains(at(ts, j)) {
      continue
    }
    let stop = if at(ts, j) == "{" { "}" } else { "]" }
    j += 1
    while j < ts.length() && at(ts, j) != stop {
      if literal(ts, j) is Some(spec) &&
        (spec.contains("/") || at(ts, j - 2) == "path") {
        g.connect(
          node,
          packages.get_or_default(spec, spec),
          "导入包",
          ts[j].line,
        )
      }
      j += 1
    }
  }
}

///|
pub fn analyze_moonbit(files : Map[String, String]) -> Graph {
  let g = Graph::new()
  let modules : Map[String, (String, String)] = Map([])
  for path, code in files {
    let kind = match basename(path) {
      "moon.mod" | "moon.mod.json" => {
        let name = moon_setting(code, "name").unwrap_or("")
        let dir = resolve(
          dirname(path),
          moon_setting(code, "source").unwrap_or(""),
        ).unwrap_or("")
        modules[dir] = (name, path)
        "entry"
      }
      "moon.pkg" | "moon.pkg.json" => "package"
      _ =>
        if path.has_suffix("_test.mbt") || path.has_suffix("_wbtest.mbt") {
          "test"
        } else if path.has_suffix(".mbt") {
          "module"
        } else {
          continue
        }
    }
    g.add(path, kind, "MoonBit", code)
  }
  let packages : Map[String, String] = Map([])
  for node in g.nodes {
    let dir = dirname(node.path)
    if node.kind == "package" {
      let mut root = dir
      while true {
        if modules.get(root) is Some((name, manifest)) {
          let suffix = dir[root.length():].trim_start(chars="/").to_owned()
          let spec = resolve(name, suffix).unwrap_or(name)
          packages[spec] = node.path
          node.notes.push(spec)
          g.connect(g.nodes[g.index[manifest]], node.path, "包含包", 1)
          break
        }
        if root.is_empty() {
          break
        }
        root = dirname(root)
      }
    } else if node.kind == "entry" {
      node.notes.push(
        moon_setting(files[node.path], "name").unwrap_or(node.label),
      )
    } else {
      if moon_package(g, dir) is Some(pkg) {
        g.connect(g.nodes[g.index[pkg]], node.path, "包含文件", 1)
      }
      moon_source(node, files[node.path])
    }
  }
  for node in g.nodes {
    if node.kind == "package" {
      moon_imports(g, node, files[node.path], packages)
    }
  }
  g
}
