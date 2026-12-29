///|
#derive(ToJson)
pub struct Symbol {
  name : String
  role : String
  line : Int32
}

///|
#derive(ToJson)
pub struct Node {
  path : String
  label : String
  kind : String
  language : String
  lines : Int32
  symbols : Array[Symbol]
  notes : Array[String]
  external : Array[String]
}

///|
#derive(ToJson)
pub struct Edge {
  source : Int32
  target : Int32
  kind : String
  line : Int32
}

///|
pub struct Graph {
  nodes : Array[Node]
  edges : Array[Edge]
  index : Map[String, Int32]
  seen : Map[(Int32, Int32, String), Bool]
}

///|
pub fn Graph::new() -> Graph {
  { nodes: [], edges: [], index: {}, seen: {}, }
}

///|
pub fn Graph::add(
  self : Graph,
  path : String,
  kind : String,
  language : String,
  code : String,
) -> Unit {
  if self.index.contains(path) {
    return
  }
  let lines = if code.is_empty() {
    0
  } else {
    code.trim_end(chars="\n").split("\n").count()
  }
  self.index[path] = self.nodes.length()
  self.nodes.push({
    path,
    label: basename(path),
    kind,
    language,
    lines,
    symbols: [],
    notes: [],
    external: [],
  })
}

///|
pub fn Graph::connect(
  self : Graph,
  node : Node,
  path : String,
  kind : String,
  line : Int32,
) -> Unit {
  let source = self.index[node.path]
  guard self.index.get(path) is Some(target) else {
    if !path.is_empty() && !node.external.contains(path) {
      node.external.push(path)
    }
    return
  }
  let key = (source, target, kind)
  if source != target && !self.seen.contains(key) {
    self.seen[key] = true
    self.edges.push({ source, target, kind, line, })
  }
}

///|
fn basename(path : String) -> String {
  match path.rev_find("/") {
    Some(i) => path[i + 1:].to_owned()
    None => path
  }
}

///|
pub fn dirname(path : String) -> String {
  match path.rev_find("/") {
    Some(i) => path[:i].to_owned()
    None => ""
  }
}

///|
/// Resolve within the imported folder. Never interpret a path as a host URL.
pub fn resolve(dir : String, path : String) -> String? {
  let parts = []
  for part in (dir + "/" + path).split("/") {
    match part {
      "." | "" => ()
      ".." => if parts.pop() is None { return None }
      _ => parts.push(part.to_owned())
    }
  }
  Some(parts.join("/"))
}

///|
pub fn Node::symbol(
  self : Node,
  name : String,
  role : String,
  line : Int32,
) -> Unit {
  if !name.is_empty() {
    self.symbols.push({ name, role, line, })
  }
}
