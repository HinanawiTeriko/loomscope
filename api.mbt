///|
pub fn version() -> String {
  "0.1.0"
}

///|
/// One path policy for the file picker and the analysis boundary.
pub fn profile_for(path : String) -> String {
  let path = path.replace_all(old="\\", new="/")
  if path.contains(":") || path.contains("\u0000") {
    return ""
  }
  for part in path.split("/") {
    match part {
      ""
      | "."
      | ".."
      | ".git"
      | ".godot"
      | ".mooncakes"
      | "_build"
      | "node_modules"
      | "dist"
      | "target"
      | "build"
      | "coverage"
      | ".venv"
      | "venv"
      | "__pycache__"
      | ".next"
      | ".cache"
      | "vendor" => return ""
      _ => ()
    }
  }
  match basename(path) {
    "moon.pkg" | "moon.mod" | "moon.pkg.json" | "moon.mod.json" => "moonbit"
    "go.mod" => "go"
    "project.godot" => "godot"
    _ =>
      match extension(path) {
        "tscn" | "tres" | "gd" | "cs" => "godot"
        "mbt" => "moonbit"
        "py" => "python"
        "java" => "java"
        "go" => "go"
        "rs" => "rust"
        "c"
        | "cc"
        | "cpp"
        | "cxx"
        | "h"
        | "hh"
        | "hpp"
        | "hxx"
        | "inl"
        | "ipp" => "cpp"
        ext => if web_extensions.contains(ext) { "web" } else { "" }
      }
  }
}

///|
fn sections(profile : String, node : Node) -> Json {
  let (symbols, notes, external) = match profile {
    "go" => ("包级声明与方法", "包与模块", "外部与未解析包")
    "rust" => ("模块与声明", "模块路径", "外部与未解析路径")
    "cpp" =>
      ("类型、函数与宏", "命名空间", "系统与未解析头文件")
    "python" => ("类与函数", "模块", "第三方与未解析模块")
    "java" => ("类型与方法", "包名", "外部与未解析导入")
    "moonbit" => ("声明与测试", "包路径", "外部与未解析包")
    "godot" =>
      match node.kind {
        "scene" => ("场景节点", "信号连接", "未索引资源")
        "entry" => ("入口", "项目名称", "未索引资源")
        _ => ("类型与成员", "基类", "未索引资源")
      }
    _ => ("导出符号", "模块", "外部与未解析依赖")
  }
  { "symbols": symbols, "notes": notes, "external": external }
}

///|
fn decode_files(raw : String) -> Map[String, String] raise {
  @json.from_json(@json.parse(raw))
}

///|
/// Analyze relative file paths without mutating the input. Ignore unrelated
/// files. Return None for unknown profiles or conflicting normalized paths.
pub fn analyze_files(profile : String, sources : Map[String, String]) -> Graph? {
  let files : Map[String, String] = Map([])
  for path, source in sources {
    if profile_for(path) != profile {
      continue
    }
    let key = path.replace_all(old="\\", new="/")
    if files.contains(key) {
      return None
    }
    files[key] = source
  }
  let g = match profile {
    "web" => analyze_web(files)
    "go" => analyze_go(files)
    "rust" => analyze_rust(files)
    "cpp" => analyze_cpp(files)
    "python" => analyze_python(files)
    "java" => analyze_java(files)
    "moonbit" => analyze_moonbit(files)
    "godot" => analyze_godot(files)
    _ => return None
  }
  Some(g)
}

///|
/// The JS host passes only relative paths and UTF-8 text. File contents do
/// not need to be sent back with the graph.
pub fn analyze(profile : String, raw : String) -> String {
  let files = decode_files(raw) catch {
    _ => return "{\"error\":\"无法解析文件列表\"}"
  }
  guard analyze_files(profile, files) is Some(g) else {
    return "{\"error\":\"未知的项目类型或重复路径\"}"
  }
  let result : Json = {
    "nodes": @json.to_json(g.nodes),
    "edges": @json.to_json(g.edges),
    "sections": @json.to_json(g.nodes.map(node => sections(profile, node))),
  }
  result.stringify()
}
