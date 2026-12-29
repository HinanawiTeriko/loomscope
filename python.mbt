///|
fn python_target(g : Graph, path : String) -> String? {
  for candidate in [path + "/__init__.py", path + ".py"] {
    if g.index.contains(candidate) {
      return Some(candidate)
    }
  }
  None
}

///|
fn python_import(
  g : Graph,
  node : Node,
  spec : String,
  imported : String,
  line : Int32,
) -> Unit {
  let rel = spec.has_prefix(".")
  let rest = spec.trim_start(chars=".")
  let path = rest.replace_all(old=".", new="/").to_owned()
  let bases = if rel {
    let mut base = dirname(node.path)
    for _ in 1..<(spec.length() - rest.length()) {
      if base.is_empty() {
        return
      }
      base = dirname(base)
    }
    [base]
  } else {
    ["", "src"]
  }
  for base in bases {
    let dir = resolve(base, path).unwrap_or("")
    if imported != "" && imported != "*" {
      let sub = resolve(dir, imported).unwrap_or("")
      if python_target(g, sub) is Some(file) {
        g.connect(node, file, "导入", line)
        return
      }
    }
    if python_target(g, dir) is Some(file) {
      g.connect(node, file, "导入", line)
      return
    }
  }
  let missing = if rest.is_empty() { spec + imported } else { spec }
  g.connect(node, missing, "导入", line)
}

///|
fn python_file(g : Graph, node : Node, code : String) -> Unit {
  // Join escaped physical lines without changing declaration line numbers.
  let raw = tokenize(code, hash_comments=true)
  let ts : Array[Token] = []
  let mut joined = 0
  let mut logical = 0
  for i, t in raw {
    if t.line != joined {
      logical = t.line
    }
    if at(raw, i) == "\\" &&
      raw.get(i + 1) is Some(next) &&
      next.line == t.line + 1 {
      joined = next.line
      continue
    }
    ts.push({ ..t, line: logical, })
  }
  let mut i = 0
  while i < ts.length() {
    let keyword = at(ts, i)
    let line = ts[i].line
    i += 1
    match keyword {
      "def" | "class" => node.symbol(at(ts, i), keyword, line)
      "from" | "import" => {
        let mut spec = ""
        if keyword == "from" {
          while i < ts.length() && ts[i].line == line && at(ts, i) != "import" {
            spec += at(ts, i)
            i += 1
          }
          if at(ts, i) != "import" || ts[i].line != line {
            continue
          }
          i += 1
        }
        let paren = at(ts, i) == "("
        if paren {
          i += 1
        }
        while i < ts.length() && (paren || ts[i].line == line) {
          let mut name = ""
          while i < ts.length() &&
                (paren || ts[i].line == line) &&
                ![",", "as", ")", ";"].contains(at(ts, i)) {
            name += at(ts, i)
            i += 1
          }
          if name != "" {
            if spec == "" {
              python_import(g, node, name, "", line)
            } else {
              python_import(g, node, spec, name, line)
            }
          }
          if at(ts, i) == "as" {
            i += 2
          }
          if at(ts, i) != "," {
            break
          }
          i += 1
        }
      }
      _ => ()
    }
  }
}

///|
pub fn analyze_python(files : Map[String, String]) -> Graph {
  let g = Graph::new()
  for path, code in files {
    if extension(path) != "py" {
      continue
    }
    let name = basename(path)
    let kind = match name {
      "__init__.py" => "package"
      "__main__.py" | "main.py" | "app.py" => "entry"
      _ =>
        if name.has_prefix("test_") || name.has_suffix("_test.py") {
          "test"
        } else {
          "module"
        }
    }
    g.add(path, kind, "Python", code)
  }
  for node in g.nodes {
    python_file(g, node, files[node.path])
  }
  g
}
