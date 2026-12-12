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
