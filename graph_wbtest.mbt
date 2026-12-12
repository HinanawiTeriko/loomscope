///|
test "project-relative paths preserve nested names and reject escaping the root" {
  assert_eq(resolve("src/ui", ".././data/a.ts"), Some("src/data/a.ts"))
  assert_eq(resolve("", "../a.ts"), None)
  assert_eq(dirname("main.ts"), "")
}

///|
test "edges keep first line per relation and never dangle" {
  let g = Graph::new()
  g.add("src/a.ts", "module", "TypeScript", "a\nb\n")
  g.add("b.ts", "module", "TypeScript", "")
  let a = g.nodes[0]
  g.connect(a, "b.ts", "import", 1)
  g.connect(a, "b.ts", "import", 2)
  g.connect(a, "src/a.ts", "import", 2)
  g.connect(a, "missing", "import", 3)
  assert_eq(a.label, "a.ts")
  assert_eq(a.lines, 2)
  assert_eq(g.edges.length(), 1)
  assert_eq(g.edges[0].line, 1)
  assert_eq(a.external, ["missing"])
}
