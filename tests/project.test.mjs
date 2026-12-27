import test from "node:test"
import assert from "node:assert/strict"
import { folder, readSources } from "../dist/project.js"
import { profiles } from "../dist/examples.js"
import { analyze } from "../dist/engine.js"

test("every example passes through the compiled MoonBit engine", () => {
  for (const [key, def] of Object.entries(profiles)) {
    const { nodes, edges } = JSON.parse(analyze(key, JSON.stringify(def.files)))
    assert.equal(nodes.length, Object.keys(def.files).length)
    assert.ok(edges.length >= nodes.length - 1)
  }
})

test("a mixed folder reads only selected sources and reports skipped files", async () => {
  function file(name, size = 8) {
    return { webkitRelativePath: "root/" + name, size, text: async () => "test" }
  }
  const input = folder([file("moon.mod"), file("big.py", 900000), file("a.py"), file(".venv/b.py")])
  assert.equal(input.preferred, "moonbit")
  const result = await readSources(input, "python", new AbortController().signal)
  assert.deepEqual(Object.keys(result.sources), ["a.py"])
  assert.equal(result.skipped, 1)
})

for (const [key, marker, file] of [
  ["cpp", "CMakeLists.txt", "src/compute.cxx"],
  ["go", "go.mod", "pkg/util.go"],
  ["rust", "Cargo.toml", "src/lib.rs"],
  ["python", "pyproject.toml", "api.py"],
  ["java", "build.gradle.kts", "src/main/java/Service.java"],
]) {
  test(key + " root marker wins over web assets regardless of file order", () => {
    const files = [file, "ui/1.js", "ui/2.js", "ui/3.js", marker].map(path =>
      ({webkitRelativePath: "demo/" + path}))
    assert.equal(folder(files).preferred, key)
    assert.equal(folder(files.reverse()).preferred, key)
  })
}

test("build artifacts and unused build markers do not change the selected language", () => {
  const files = ["CMakeLists.txt", "build/main.cpp", "target/out.rs", "Cargo.toml", "vendor/a.go", "app.py"]
  const input = folder(files.map(path => ({webkitRelativePath:"root/" + path})))
  assert.equal(input.preferred, "python")
  assert.equal(Object.values(input.groups).flat().length, 1)
})

test("the file cap counts readable files only and an aborted import does not read any file", async () => {
  let reads = 0
  const files = Array.from({ length: 603 }, (_, i) => ({
    webkitRelativePath: "demo/f" + i + ".rs", size: 10,
    text: async () => {
      reads++
      if (i === 0) throw new Error("unreadable")
      if (i === 1) return "\0"
      return "fn f() {}"
    },
  }))
  const input = folder(files)
  await assert.rejects(readSources(input, "rust", AbortSignal.abort()), { name: "AbortError" })
  assert.equal(reads, 0)
  const result = await readSources(input, "rust", new AbortController().signal)
  assert.equal(Object.keys(result.sources).length, 600)
  assert.equal(result.skipped, 3)
  assert.equal(reads, 602)
})

test("all profiles handle empty input, mixed folders and incomplete edits", () => {
  const mixed = Object.assign({}, ...Object.values(profiles).map(profile => profile.files))
  for (const [key, { files }] of Object.entries(profiles)) {
    assert.deepEqual(JSON.parse(analyze(key, "{}")).nodes, [])
    const graph = JSON.parse(analyze(key, JSON.stringify(mixed)))
    assert.deepEqual(graph.nodes.map(node => node.path).sort(), Object.keys(files).sort())
    const fragments = Object.fromEntries(Object.entries(files).map(([p, s]) => [p, s.slice(0, 24) + "\n/*"]))
    const partial = JSON.parse(analyze(key, JSON.stringify(fragments)))
    assert.equal(partial.nodes.length, graph.nodes.length)
    for (const { source, target } of partial.edges) {
      assert.ok(partial.nodes[source] && partial.nodes[target] && source !== target)
    }
  }
})
