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
