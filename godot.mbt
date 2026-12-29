///|
fn godot_path(node : Node, spec : String, root : String) -> String {
  if spec.has_prefix("uid://") {
    return spec
  }
  if spec.strip_prefix("res://") is Some(relative) {
    resolve(root, relative.to_owned()).unwrap_or(spec)
  } else {
    resolve(dirname(node.path), spec).unwrap_or(spec)
  }
}

///|
fn attribute(ts : Array[Token], key : String) -> String {
  for i, token in ts {
    if token.value == key && at(ts, i + 1) == "=" {
      return literal(ts, i + 2).unwrap_or(at(ts, i + 2))
    }
  }
  ""
}

///|
fn godot_resource(
  g : Graph,
  node : Node,
  code : String,
  root : String,
  uids : Map[String, String],
) -> Unit {
  let refs : Map[String, (String, Int32)] = Map([])
  let used : Map[String, Bool] = Map([])
  let mut num = 0
  for row in code.split("\n") {
    num += 1
    let line = row.trim()
    if line.is_empty() || line.has_prefix(";") {
      continue
    }
    let ts = tokenize(line.to_owned())
    if line.has_prefix("run/main_scene") {
      if literal(ts, 4) is Some(path) {
        g.connect(
          node,
          uids.get_or_default(path, godot_path(node, path, root)),
          "主场景",
          num,
        )
      }
    } else if line.has_prefix("config/name") {
      if literal(ts, 4) is Some(name) {
        node.notes.push(name)
      }
    } else if line.has_prefix("[ext_resource") {
      let spec = attribute(ts, "path")
      let uid = attribute(ts, "uid")
      let path = uids.get_or_default(
        uid,
        if spec == "" {
          uid
        } else {
          godot_path(node, spec, root)
        },
      )
      if !path.is_empty() {
        refs[attribute(ts, "id")] = (path, num)
      }
    } else if line.has_prefix("[node ") {
      let parent = attribute(ts, "parent")
      let name = attribute(ts, "name")
      let path = if parent == "" || parent == "." {
        name
      } else {
        parent + "/" + name
      }
      let role = attribute(ts, "type")
      node.symbol(path, if role == "" { "实例" } else { role }, num)
    } else if line.has_prefix("[connection ") {
      let signal = attribute(ts, "signal")
      let handler = attribute(ts, "method")
      node.notes.push(
        attribute(ts, "from") + " · " + signal + " → " + handler,
      )
    }
    for i, token in ts {
      if token.value != "ExtResource" || at(ts, i + 1) != "(" {
        continue
      }
      let id = literal(ts, i + 2).unwrap_or(at(ts, i + 2))
      if refs.get(id) is Some((path, _)) {
        let kind = match at(ts, i - 2) {
          "instance" => "实例化"
          "script" => "挂载脚本"
          _ => "资源引用"
        }
        g.connect(node, path, kind, num)
        used[id] = true
      }
    }
  }
  for id, pair in refs {
    if !used.contains(id) {
      g.connect(node, pair.0, "资源引用", pair.1)
    }
  }
}

///|
fn script_tokens(node : Node, code : String) -> Array[Token] {
  tokenize(code, hash_comments=node.language == "GDScript")
}

///|
fn godot_script(
  g : Graph,
  node : Node,
  code : String,
  root : String,
  index : GodotIndex,
) -> Unit {
  let ts = script_tokens(node, code)
  for i, token in ts {
    let word = at(ts, i)
    let next = at(ts, i + 1)
    match word {
      "class" | "class_name" | "interface" | "func" | "signal" | "enum" =>
        node.symbol(next, word, token.line)
      "extends" =>
        if literal(ts, i + 1) is Some(path) {
          g.connect(node, godot_path(node, path, root), "继承", token.line)
        } else {
          node.notes.push("extends " + next)
          if index.classes.get(next) is Some(path) {
            g.connect(node, path, "继承", token.line)
          }
        }
      "load" | "preload" =>
        if next == "(" && literal(ts, i + 2) is Some(path) {
          g.connect(
            node,
            index.uids.get_or_default(path, godot_path(node, path, root)),
            "加载",
            token.line,
          )
        }
      ":" =>
        if at(ts, i - 2) == "class" {
          node.notes.push("继承 " + next)
          if index.classes.get(next) is Some(path) {
            g.connect(node, path, "继承", token.line)
          }
        }
      _ =>
        if node.language == "C#" &&
          next == "(" &&
          word != "" &&
          ["public", "private", "protected", "internal", "override", "static"].contains(
            at(ts, i - 2),
          ) {
          node.symbol(word, "方法", token.line)
        }
    }
  }
}

///|
pub fn analyze_godot(files : Map[String, String]) -> Graph {
  let g = Graph::new()
  let projects : Map[String, GodotIndex] = Map([])
  for path, code in files {
    let (kind, lang) = match extension(path) {
      "godot" =>
        if basename(path) == "project.godot" {
          ("entry", "Godot")
        } else {
          continue
        }
      "tscn" => ("scene", "TSCN")
      "tres" => ("resource", "TRES")
      "gd" => ("script", "GDScript")
      "cs" => ("script", "C#")
      _ => continue
    }
    g.add(path, kind, lang, code)
  }
  let duplicates : Map[(String, String), Bool] = Map([])
  for node in g.nodes {
    let path = node.path
    let code = files[path]
    let root = godot_root(g, path)
    let index = projects.get_or_init(root, fn() {
      { classes: Map([]), uids: Map([]), }
    })
    if node.kind == "scene" || node.kind == "resource" {
      for row in code.split("\n") {
        if row.trim().has_prefix("[gd_") {
          let uid = attribute(tokenize(row.to_owned()), "uid")
          if uid != "" {
            if index.uids.contains(uid) {
              duplicates[(root, uid)] = true
            } else {
              index.uids[uid] = path
            }
          }
          break
        }
      }
    }
    if node.kind == "script" {
      let ts = script_tokens(g.nodes[g.index[path]], code)
      for i, _ in ts {
        if ["class", "class_name"].contains(at(ts, i)) && at(ts, i + 1) != "" {
          index.classes[at(ts, i + 1)] = path
        }
      }
    }
  }
  for pair, _ in duplicates {
    projects[pair.0].uids.remove(pair.1)
  }
  for node in g.nodes {
    let root = godot_root(g, node.path)
    let index = projects[root]
    if node.kind == "script" {
      godot_script(g, node, files[node.path], root, index)
    } else {
      godot_resource(g, node, files[node.path], root, index.uids)
    }
  }
  g
}

///|
priv struct GodotIndex {
  classes : Map[String, String]
  uids : Map[String, String]
}

///|
fn godot_root(g : Graph, path : String) -> String {
  let mut root = dirname(path)
  while !root.is_empty() && !g.index.contains(root + "/project.godot") {
    root = dirname(root)
  }
  root
}
