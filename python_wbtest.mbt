///|
test "Python recognizes src layouts, packages, relative imports and multiline member lists" {
  let g = analyze_python({
    "src/pkg/cli/main.py": "'''from fake import A'''\nimport json, os as system\nfrom .. import (tools,\n model as m,)\nfrom pkg.core import run\nfrom .view import render\n# import skip\nasync def start(): pass",
    "src/pkg/core/__init__.py": "def run(): pass",
    "src/pkg/tools.py": "",
    "src/pkg/model.py": "class Item: pass",
    "src/pkg/cli/view.py": "",
  })
  let main = g.nodes[g.index["src/pkg/cli/main.py"]]
  assert_eq(main.external, ["json", "os"])
  assert_eq(main.symbols[0].name, "start")
  assert_eq(main.symbols[0].line, 8)
  assert_eq(g.edges.length(), 4)
}
