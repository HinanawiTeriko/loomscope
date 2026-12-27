///|
let web_extensions : ReadOnlyArray[String] = [
  "ts", "tsx", "js", "jsx", "mjs", "cjs", "mts", "cts", "css", "scss",
]

///|
fn web_path(g : Graph, node : Node, spec : String) -> String {
  let clean = spec.split("?").next().unwrap_or("").to_owned()
  let base = if clean.has_prefix(".") {
    resolve(dirname(node.path), clean)
  } else if clean.has_prefix("@/") {
    resolve("src", clean[2:].to_owned())
  } else if clean.has_prefix("/") {
    resolve("", clean)
  } else {
    None
  }
  guard base is Some(path) else { return spec }
  if g.index.contains(path) {
    return path
  }
  // Try all sibling files before falling back to a directory entry.
  for base in [path, resolve(path, "index").unwrap_or("")] {
    for suffix in web_extensions {
      let candidate = base + "." + suffix
      if g.index.contains(candidate) {
        return candidate
      }
    }
  }
  let suffixes = match extension(path) {
    "js" => ["ts", "tsx"]
    "mjs" => ["mts"]
    "cjs" => ["cts"]
    _ => []
  }
  if path.rev_find(".") is Some(dot) {
    for suffix in suffixes {
      let candidate = path[:dot + 1].to_owned() + suffix
      if g.index.contains(candidate) {
        return candidate
      }
    }
  }
  spec
}

///|
fn web_file(g : Graph, node : Node, code : String) -> Unit {
  let ts = tokenize(code)
  for i, token in ts {
    let keyword = at(ts, i)
    let mut pos = i + 1
    let mut kind = "导入"
    match keyword {
      "require" | "import" =>
        if at(ts, i - 1) == "." {
          continue
        } else if at(ts, pos) == "(" {
          if ![")", ","].contains(at(ts, pos + 2)) ||
            literal(ts, pos + 1).unwrap_or("").contains("${") {
            continue
          }
          if keyword == "import" {
            kind = "动态导入"
          }
          pos += 1
        } else if keyword == "require" || literal(ts, pos) is None {
          continue
        }
      "from" => if at(ts, i - 1) == "." { continue }
      "export" => {
        if at(ts, pos) == "default" {
          pos += 1
        }
        if at(ts, pos) == "async" {
          pos += 1
        }
        let role = at(ts, pos)
        match role {
          "function"
          | "class"
          | "const"
          | "let"
          | "enum"
          | "interface"
          | "type"
          | "var" => node.symbol(at(ts, pos + 1), role, token.line)
          "{" => {
            pos += 1
            while pos < ts.length() && at(ts, pos) != "}" {
              if at(ts, pos - 1) == "{" ||
                at(ts, pos - 1) == "," ||
                at(ts, pos - 1) == "as" {
                if at(ts, pos + 1) != "as" {
                  node.symbol(at(ts, pos), "export", ts[pos].line)
                }
              }
              pos += 1
            }
          }
          _ =>
            if at(ts, i + 1) == "default" {
              node.symbol(role, "default", token.line)
            }
        }
        continue
      }
      _ => continue
    }
    if literal(ts, pos) is Some(spec) {
      g.connect(node, web_path(g, node, spec), kind, token.line)
    }
  }
}

///|
pub fn analyze_web(files : Map[String, String]) -> Graph {
  let g = Graph::new()
  for path, code in files {
    let ext = extension(path)
    if !web_extensions.contains(ext) {
      continue
    }
    let name = basename(path)
    let (kind, lang) = match ext {
      "css" | "scss" => ("style", ext.to_upper())
      "tsx" => ("component", "TSX")
      "jsx" => ("component", "JSX")
      "ts" | "mts" | "cts" => ("module", "TypeScript")
      _ => ("module", "JavaScript")
    }
    let group = if kind == "style" {
      kind
    } else if name.contains(".test.") || name.contains(".spec.") {
      "test"
    } else if name.has_prefix("main.") ||
      name.to_lower().has_prefix("app.") ||
      path == "index." + ext {
      "entry"
    } else {
      kind
    }
    g.add(path, group, lang, code)
  }
  for node in g.nodes {
    web_file(g, node, files[node.path])
  }
  g
}
