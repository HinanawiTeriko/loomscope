///|
test "MoonBit links manifests to sources and local imports across package formats" {
  let g = analyze_moonbit({
    "moon.mod.json": "{\"name\": \"example/app\", \"source\":\"src\"}",
    "src/moon.pkg": "import { \"example/app/model\" @data, \"moonbitlang/core/json\" }",
    "src/main.mbt": "fn main { }",
    "src/model/moon.pkg.json": "{\"import\":[{\"path\":\"example/app\"}]}",
    "src/model/item.mbt": "pub struct Item { x : Int }\npub fn Item::load() -> Int { 0 }",
  })
  let pkg = g.nodes[g.index["src/moon.pkg"]]
  assert_eq(pkg.external, ["moonbitlang/core/json"])
  assert_eq(g.edges.length(), 6)
  assert_eq(
    g.nodes[g.index["src/model/item.mbt"]].symbols[1].name,
    "Item::load",
  )
}
