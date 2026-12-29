///|
test "only supported files enter their selected analyzer" {
  assert_eq(@loomscope.profile_for("node_modules/pkg/app.js"), "")
  assert_eq(@loomscope.profile_for(".godot/A.cs"), "")
  assert_eq(@loomscope.profile_for("src/.venv/a.py"), "")
  assert_eq(@loomscope.profile_for("src/模块/main.mbt"), "moonbit")
  let result = @loomscope.analyze("web", "{\"main.ts\":\"\",\"b.py\":\"\"}")
  assert_true(result.contains("main.ts"))
  assert_false(result.contains("b.py"))
  assert_true(result.contains("导出符号"))
  assert_true(@loomscope.analyze("godot", "null").contains("error"))
}

///|
test "Windows separators, path collisions and non-mutating analysis" {
  let files = {
    "src\\a.ts": "import './b'",
    "src/b.ts": "",
    "../bad.ts": "",
    "C:\\tmp\\a.ts": "",
    "b.py": "",
  }
  guard @loomscope.analyze_files("web", files) is Some(g) else {
    fail("valid profile")
  }
  assert_eq(g.nodes.length(), 2)
  assert_eq(g.edges.length(), 1)
  assert_eq(files.length(), 5)
  files["src/a.ts"] = ""
  assert_true(@loomscope.analyze_files("web", files) is None)
}

///|
test "invalid input stays out of the graph" {
  for raw in ["[", "[]", "null", "{\"a.py\":42}"] {
    assert_true(@loomscope.analyze("python", raw).contains("error"))
  }
  assert_true(@loomscope.analyze("other", "{}").contains("error"))
  guard @loomscope.analyze_files("python", Map([])) is Some(g) else {
    fail("empty project")
  }
  assert_eq(g.nodes.length(), 0)
}

///|
test "all profiles provide their inspector sections" {
  for
    (profile, path, title) in [
      ("web", "a.js", "导出符号"),
      ("python", "a.py", "类与函数"),
      ("java", "A.java", "类型与方法"),
      ("go", "a.go", "包级声明与方法"),
      ("rust", "a.rs", "模块与声明"),
      ("cpp", "a.hpp", "类型、函数与宏"),
      ("moonbit", "a.mbt", "声明与测试"),
      ("godot", "a.tscn", "场景节点"),
    ] {
    let raw = "{\"\{path}\":\"\"}"
    let result = @loomscope.analyze(profile, raw)
    assert_true(result.contains(path))
    assert_true(result.contains(title))
  }
}
