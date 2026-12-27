///|
test "Go import groups include production files and skip tests" {
  let g = analyze_go({
    "go.mod": "module x.dev/app // v1",
    "cmd/main.go": "package main\nimport (\n lib \"x.dev/app/p\"\n _ \"fmt\"\n)\nfunc main(){lib.Run()}",
    "p/a.go": "package p\nfunc Run() { help() }",
    "p/b.go": "package p\nfunc help() {}",
    "p/a_test.go": "package p\nfunc TestRun() { Run() }",
  })
  assert_eq(g.nodes[1].external, ["fmt"])
  assert_eq(g.nodes[1].kind, "entry")
  assert_true(g.seen.contains((1, 2, "导入包")))
  assert_true(g.seen.contains((1, 3, "导入包")))
  assert_false(g.seen.contains((1, 4, "导入包")))
  assert_true(g.seen.contains((2, 3, "同包引用")))
  assert_true(g.seen.contains((4, 2, "同包引用")))
}

///|
test "Go nested modules and receiver methods" {
  let g = analyze_go({
    "go.mod": "module one",
    "sub/go.mod": "module two",
    "main.go": "package main\nimport \"two/pkg\"",
    "sub/pkg/item.go": "package pkg\ntype Item struct{}\nfunc (i *Item) View() {}",
  })
  assert_true(g.seen.contains((1, 3, "包含文件")))
  assert_false(g.seen.contains((0, 3, "包含文件")))
  assert_true(g.seen.contains((2, 3, "导入包")))
  assert_eq(g.nodes[3].symbols[1].name, "View")
}

///|
test "Go local symbols work without go.mod and ignore strings and comments" {
  let g = analyze_go({
    "a.go": "package main\n// Run()\nfunc f(){ println(\"Run\") }",
    "b.go": "package main\nfunc Run(){}",
    "c.go": "package main\nfunc h(){Run()}",
  })
  assert_eq(g.edges.length(), 1)
  assert_true(g.seen.contains((2, 1, "同包引用")))
}
