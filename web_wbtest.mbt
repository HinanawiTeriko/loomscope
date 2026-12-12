///|
test "Web resolves aliases, extensionless modules, dynamic imports, and re-exports" {
  let g = analyze_web({
    "src/main.ts": "/* import 'lost' */ import React from 'react'\nimport { x }\n from './lib'\nexport { z as Z } from '@/z.js'\nimport('./ui/Card')\nrequire('./main.css')",
    "src/ui/Card.tsx": "export default function Card() {}",
    "src/lib/index.ts": "export const x = 3",
    "src/z.ts": "export type z = string",
    "src/main.css": "/* @import 'other'; */",
  })
  let main = g.nodes[g.index["src/main.ts"]]
  assert_eq(main.external, ["react"])
  assert_eq(main.kind, "entry")
  assert_eq(g.nodes[g.index["src/main.css"]].kind, "style")
  assert_eq(main.symbols[0].name, "Z")
  assert_eq(g.edges.length(), 4)
  assert_eq(g.edges[2].kind, "动态导入")
  assert_eq(g.nodes[g.index["src/ui/Card.tsx"]].symbols[0].name, "Card")
}
