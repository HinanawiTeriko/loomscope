///|
fn java_dotted(ts : Array[Token], start : Int32) -> (String, Int32) {
  let parts = [at(ts, start)]
  let mut pos = start + 1
  while at(ts, pos) == "." &&
        (identifier(at(ts, pos + 1)) || at(ts, pos + 1) == "*") {
    parts.push(at(ts, pos + 1))
    pos += 2
  }
  (parts.join("."), pos)
}

///|
/// Use declared packages, independently of Maven or Gradle source roots.
fn java_index(
  g : Graph,
  types : Map[String, String],
  path : String,
  code : String,
) -> String {
  let ts = tokenize(code, java=true)
  let mut pkg = ""
  let symbols : Array[Symbol] = []
  let mut depth = 0
  let mut owner = ""
  let mut parens = 0
  let mut assigned = false
  let mut kind = "class"
  for i, t in ts {
    let word = at(ts, i)
    let prev = at(ts, i - 1)
    match word {
      "package" => pkg = java_dotted(ts, i + 1).0
      "{" => {
        depth += 1
        assigned = false
      }
      "}" => {
        depth -= 1
        assigned = false
      }
      "(" => parens += 1
      ")" => parens -= 1
      "=" => if depth == 1 && parens == 0 { assigned = true }
      ";" => assigned = false
      "class" | "interface" | "enum" | "record" => {
        let name = at(ts, i + 1)
        if prev == "." || !identifier(name) || depth > 1 {
          continue
        }
        if depth == 0 {
          owner = name
        }
        let nested = if depth == 0 { name } else { owner + "." + name }
        let key = if pkg == "" { nested } else { pkg + "." + nested }
        // Duplicate qualified names across source roots are ambiguous.
        types[key] = if types.contains(key) { "" } else { path }
        if depth == 0 && name + ".java" == basename(path) {
          kind = word
        }
        symbols.push({ name, role: word, line: t.line, })
      }
      _ =>
        if depth == 1 &&
          parens == 0 &&
          !assigned &&
          identifier(word) &&
          at(ts, i + 1) == "(" &&
          prev != "new" &&
          prev != "record" &&
          prev != "@" &&
          (identifier(prev) || prev == ">" || prev == "]" || word == owner) {
          symbols.push({
            name: word,
            role: if word == owner {
              "构造器"
            } else {
              "方法"
            },
            line: t.line,
          })
        }
    }
  }
  if path.has_suffix("Test.java") ||
    path.has_suffix("Tests.java") ||
    ("/" + path).contains("/src/test/") {
    kind = "test"
  } else if symbols.any(s => s.name == "main" && s.role == "方法") {
    kind = "entry"
  }
  g.add(path, kind, "Java", code)
  let node = g.nodes[g.index[path]]
  node.notes.push(if pkg.is_empty() { "默认包" } else { pkg })
  node.symbols.push_iter(symbols.iter())
  pkg
}

///|
priv struct JavaScope {
  pkg : String
  types : Map[String, String]
  imports : Map[String, String]
  wildcards : Array[String]
}

///|
/// An explicit import shadows wildcard matches, even for external types.
fn JavaScope::lookup(self : JavaScope, name : String) -> String? {
  if self.imports.get(name) is Some(fqn) {
    return self.types.get(fqn)
  }
  let qualified = if self.pkg == "" { name } else { self.pkg + "." + name }
  if self.types.get(qualified) is Some(path) {
    return Some(path)
  }
  let mut result : String? = None
  for pkg in self.wildcards {
    if self.types.get(pkg + "." + name) is Some(path) {
      if result is Some(other) && other != path {
        return None
      }
      result = Some(path)
    }
  }
  result
}

///|
fn java_links(
  g : Graph,
  node : Node,
  scope : JavaScope,
  ts : Array[Token],
) -> Unit {
  // Prefer a specific relationship over a redundant import edge.
  let links : Map[String, (String, Int32)] = Map([])
  let mut relation = "引用"
  let mut angles = 0
  let mut header = false
  let mut i = 0
  while i < ts.length() {
    let word = at(ts, i)
    let line = ts[i].line
    if word == "package" || word == "import" {
      let is_static = at(ts, i + 1) == "static"
      let (spec, end) = java_dotted(ts, if is_static { i + 2 } else { i + 1 })
      i = end
      if word == "package" {
        continue
      }
      if !is_static && spec.strip_suffix(".*") is Some(prefix) {
        let prefix = prefix.to_owned()
        scope.wildcards.push(prefix)
        if !scope.types
          .keys()
          .any(name => {
            name.strip_prefix(prefix + ".") is Some(rest) && !rest.contains(".")
          }) {
          node.external.push(spec)
        }
        continue
      }
      let mut target = spec
      if is_static {
        if spec.rev_find(".") is Some(dot) {
          target = spec[:dot].to_owned()
        }
      } else if spec.rev_find(".") is Some(dot) {
        scope.imports[spec[dot + 1:].to_owned()] = spec
      }
      if scope.types.get(target) is Some(path) && path != "" {
        links[path] = (if is_static { "静态导入" } else { "导入" }, line)
      } else {
        node.external.push(spec)
      }
      continue
    }
    match word {
      "class" | "record" | "interface" | "enum" =>
        if at(ts, i - 1) != "." {
          header = true
          angles = 0
          relation = "引用"
        }
      "{" | ";" => {
        header = false
        relation = "引用"
      }
      "<" => if header { angles += 1 }
      ">" => if header && angles > 0 { angles -= 1 }
      "extends" | "implements" | "permits" =>
        if header && angles == 0 {
          relation = match word {
            "extends" => "继承"
            "implements" => "实现"
            _ => "许可子类"
          }
        }
      _ =>
        if identifier(word) && at(ts, i - 1) != "." {
          let (dotted, end) = java_dotted(ts, i)
          let mut target = scope.lookup(word)
          if end > i + 1 {
            let mut name = dotted
            while name.rev_find(".") is Some(dot) {
              if scope.types.get(name) is Some(path) {
                target = Some(path)
                break
              }
              name = name[:dot].to_owned()
            }
            i = end - 1
          }
          if target is Some(path) && path != "" {
            let kind = if header && angles == 0 { relation } else { "引用" }
            if !links.contains(path) || kind != "引用" {
              links[path] = (kind, line)
            }
          }
        }
    }
    i += 1
  }
  for path, info in links {
    g.connect(node, path, info.0, info.1)
  }
}

///|
fn analyze_java(files : Map[String, String]) -> Graph {
  let g = Graph::new()
  let types : Map[String, String] = Map([])
  let packages : Map[String, String] = Map([])
  for path, code in files {
    if extension(path) == "java" {
      packages[path] = java_index(g, types, path, code)
    }
  }
  for node in g.nodes {
    let scope : JavaScope = {
      pkg: packages[node.path],
      types,
      imports: Map([]),
      wildcards: [],
    }
    java_links(g, node, scope, tokenize(files[node.path], java=true))
  }
  g
}
