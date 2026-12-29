const { chromium } = require("playwright-core")
const { test, before, after, beforeEach, afterEach } = require("node:test")
const assert = require("node:assert/strict")
const { createServer } = require("node:http")
const { readFile } = require("node:fs/promises")
const { join } = require("node:path")

let browser, server, page
const errors = []

before(async () => {
  server = createServer(async (req, res) => {
    const file = req.url === "/" ? "index.html" : req.url.slice(1)
    const mime = {js:"text/javascript", css:"text/css", html:"text/html", svg:"image/svg+xml"}
    try {
      if (!/^[\w-]+\.\w+$/.test(file)) throw new Error("Invalid path")
      const content = await readFile(join(__dirname, "../dist", file))
      res.writeHead(200, {"Content-Type": mime[file.split(".")[1]]}).end(content)
    } catch { res.writeHead(404).end() }
  })
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve))
  browser = await chromium.launch({ executablePath: process.env.CHROMIUM_EXECUTABLE })
})

beforeEach(async () => {
  page = await browser.newPage({ viewport: { width: 1366, height: 820 }, reducedMotion: "reduce" })
  page.setDefaultTimeout(4500)
  page.on("pageerror", err => errors.push(err.message))
  await page.goto("http://127.0.0.1:" + server.address().port)
  await page.waitForSelector("#details h2")
})

afterEach(async () => { await page?.close() })

after(async () => {
  await browser?.close()
  server?.close()
  assert.deepEqual(errors, [])
})

// Find the selected entry from the rendered pixels, without a debug API.
async function entryCenter() {
  // The inspector changes CSS width before ResizeObserver repaints the bitmap.
  await page.waitForFunction(() => {
    const canvas = document.querySelector("#graph")
    return canvas.width === canvas.clientWidth * devicePixelRatio &&
      canvas.height === canvas.clientHeight * devicePixelRatio
  })
  return page.locator("#graph").evaluate(canvas => {
    const ctx = canvas.getContext("2d")
    const { width, height } = canvas
    const data = ctx.getImageData(0, 0, width, height).data
    let longest = 0, point
    for (let y = 0; y < height; y++) {
      let run = 0
      for (let x = 0; x < width; x++) {
        const i = (y * width + x) * 4
        run = data[i] === 114 && data[i+1] === 84 && data[i+2] === 232 && data[i+3] === 255 ? run + 1 : 0
        if (run > longest) {
          point = [x - run / 2, y + canvas.getBoundingClientRect().top]
          longest = run
        }
      }
    }
    // The widest scanline can be several pixels above the center.
    const column = Math.round(point[0])
    const purple = y => {
      const i = (y * width + column) * 4
      return data[i] === 114 && data[i + 1] === 84 && data[i + 2] === 232
    }
    let top = Math.round(point[1] - canvas.getBoundingClientRect().top)
    let bottom = top
    while (purple(top - 1)) top--
    while (purple(bottom + 1)) bottom++
    point[1] = (top + bottom) / 2 + canvas.getBoundingClientRect().top
    return point
  })
}

test("drag pins a node, release restores movement, click restores the panel", async () => {
  assert.equal(await page.textContent("#details h2"), "App.tsx")
  const [x,y] = await entryCenter()
  await page.mouse.move(x, y)
  await page.mouse.down()
  await page.mouse.move(x + 62, y + 41, { steps: 5 })
  await page.mouse.up()
  await page.waitForSelector("#unpin")
  await page.click("#unpin")
  const [px, py] = await entryCenter()
  assert.ok(Math.abs(px-x-62) < 5 && Math.abs(py-y-41) < 5)
  await page.click("#dismiss")
  await page.mouse.click(...await entryCenter())
  await page.waitForSelector("#details h2")
  const previous = await page.textContent("#percent")
  await page.click("#more")
  assert.notEqual(await page.textContent("#percent"), previous)
  await page.click("#fit")
})

test("declaration links focus the source line, file links change selection", async () => {
  await page.locator(".symbol").first().click()
  assert.match(await page.textContent("#source .current"), /export type ViewMode/)
  await page.keyboard.press("Escape")
  await page.getByText("Editor.tsx", {exact:true}).click()
  assert.equal(await page.textContent("#details h2"), "Editor.tsx")
})

test("search finds hidden nodes by symbol and restores the category", async () => {
  await page.click("#filter")
  await page.locator("#filters label").filter({ hasText: "组件" }).click()
  await page.keyboard.press("Control+k")
  await page.fill("#query", "NoteList")
  await page.keyboard.press("Enter")
  assert.equal(await page.textContent("#details h2"), "NoteList.tsx")
  assert.equal(await page.locator("#filter.active").count(), 0)
})

test("a mixed local folder is re-analyzed on type change and empty types clear stale details", async () => {
  const { mkdtemp, writeFile, rm } = require("node:fs/promises")
  const dir = await mkdtemp(join(require("node:os").tmpdir(), "loomscope-test-"))
  try {
    for (const [name, content] of Object.entries({
      "main.py": "from helpers import run\nclass Demo: pass\nrun()",
      "helpers.py": "def run(): pass",
      "moon.mod": 'name = "demo/local"',
      "moon.pkg": "options()",
      "hello.mbt": "fn main { println(1) }",
      "main.ts": 'import "./safe"\nexport const text = "<img src=x>"',
      "safe.ts": "export function safe() {}",
    })) await writeFile(join(dir, name), content)
    await page.setInputFiles("#files", dir)
    await page.getByText("3 个节点 · 2 条关系").waitFor()
    assert.equal(await page.inputValue("#profile"), "moonbit")
    assert.match(await page.textContent("#details"), /包路径/)
    await page.selectOption("#profile", "python")
    await page.getByText("类与函数").waitFor()
    assert.match(await page.textContent("#details"), /导入模块/)
    assert.equal(await page.textContent("#counts"), "2 个节点 · 1 条关系")
    await page.selectOption("#profile", "godot")
    await page.getByText(/未找到可分析的 Godot/).waitFor()
    assert.equal(await page.isVisible("#inspector"), false)
    await page.selectOption("#profile", "web")
    await page.getByText("导出符号").waitFor()
    await page.click(".source-button")
    assert.equal(await page.locator("#source img").count(), 0)
    assert.match(await page.textContent("#source"), /<img src=x>/)
    await page.keyboard.press("Escape")
  } finally {
    await rm(dir, { recursive: true })
  }
})

test("Godot details show instances and signals, compact screens retain an inspector", async () => {
  await page.selectOption("#project", "godot")
  await page.getByText("场景节点").waitFor()
  assert.match(await page.textContent("#details"), /timeout/)
  await page.setViewportSize({ width: 390, height: 844 })
  await page.click("#dismiss")
  await page.click("#reopen")
  assert.equal(await page.textContent("#details h2"), "Sky.tscn")
  assert.equal(await page.evaluate(() => document.body.scrollWidth), 390)
  await page.setViewportSize({ width: 1366, height: 820 })
})

test("Java demo links implementations and imports Maven folders without executing a build", async () => {
  await page.selectOption("#project", "java")
  await page.getByText("类型与方法").waitFor()
  await page.fill("#query", "MemoryCatalog.java")
  await page.press("#query", "Enter")
  assert.match(await page.textContent("#details"), /java.util.ArrayList/)
  await page.locator(".detail-row").filter({ hasText: "实现" }).click()
  assert.equal(await page.textContent("#details h2"), "Catalog.java")
  await page.locator(".symbol").filter({ hasText: "size" }).click()
  assert.match(await page.textContent("#source .current"), /int size\(\)/)
  await page.keyboard.press("Escape")

  const { mkdtemp, mkdir, writeFile, rm } = require("node:fs/promises")
  const root = await mkdtemp(join(require("node:os").tmpdir(), "loomscope-java-"))
  try {
    const src = join(root, "src/main/java/shop")
    await mkdir(src, { recursive: true })
    await writeFile(join(root, "pom.xml"), "<project/>")
    for (const n of ["a", "b", "c"]) await writeFile(join(root, n + ".js"), "")
    await writeFile(join(src, "Order.java"), "package shop; class Order extends Entity {}")
    await writeFile(join(src, "Entity.java"), "package shop; class Entity {}")
    await page.setInputFiles("#files", root)
    await page.getByText("2 个节点 · 1 条关系").waitFor()
    assert.equal(await page.inputValue("#profile"), "java")
    assert.match(await page.textContent("#details"), /继承/)
    assert.match(await page.textContent("#details"), /shop/)
  } finally {
    await rm(root, { recursive: true })
  }
})

for (const [key, file, symbol, declaration, section] of [
  ["go", "hello.go", "Hello", "func Hello", "包级声明与方法"],
  ["rust", "point.rs", "distance", "pub fn distance", "模块与声明"],
  ["cpp", "vector.hpp", "length", "double length", "类型、函数与宏"],
]) {
  test(key + " example opens a declaration at the correct source line", async () => {
    await page.selectOption("#project", key)
    await page.waitForSelector("#details h2")
    await page.fill("#query", file)
    await page.press("#query", "Enter")
    assert.equal(await page.textContent("#details h2"), file)
    assert.ok((await page.textContent("#details")).includes(section))
    await page.locator(".symbol").filter({ hasText: symbol }).first().click()
    assert.ok((await page.textContent("#source .current")).includes(declaration))
    await page.keyboard.press("Escape")
  })
}

test("a mixed folder can switch among C, Go and Rust without retaining old data", async () => {
  const { mkdtemp, writeFile, rm } = require("node:fs/promises")
  const root = await mkdtemp(join(require("node:os").tmpdir(), "loomscope-mixed-"))
  try {
    for (const [name, text] of Object.entries({
      "main.c": '#include "point.h"\nint main(void) { return 0; }',
      "point.h": "struct Point { int x; };",
      "CMakeLists.txt": "project(Point)",
      "main.go": "package main\nfunc main() {}",
      "lib.rs": "mod util;",
      "util.rs": "pub fn run() {}",
    })) await writeFile(join(root, name), text)
    await page.setInputFiles("#files", root)
    await page.getByText("头文件依赖").waitFor()
    assert.equal(await page.inputValue("#profile"), "cpp")
    await page.selectOption("#profile", "go")
    await page.getByText("包级声明与方法").waitFor()
    assert.equal(await page.textContent("#counts"), "1 个节点 · 0 条关系")
    await page.selectOption("#profile", "rust")
    await page.getByText("模块与声明").waitFor()
    assert.equal(await page.textContent("#counts"), "2 个节点 · 1 条关系")
    assert.equal(await page.textContent("#details h2"), "lib.rs")
    await page.selectOption("#profile", "go")
    await page.selectOption("#profile", "cpp")
    await page.getByText("头文件依赖").waitFor()
    assert.equal(await page.textContent("#details h2"), "main.c")
  } finally {
    await rm(root, { recursive: true })
  }
})

test("trace a transitive dependency and reset a reverse filter on navigation", async () => {
  const target = page.locator(".route-target")
  await target.selectOption({ label: "src/main.tsx" })
  assert.match(await page.innerText(".route"), /没有通往/)
  await target.selectOption({ label: "src/lib/date.ts" })
  assert.deepEqual(await page.locator(".route button").allTextContents(),
    ["src/App.tsx", "src/components/Sidebar.tsx", "src/components/NoteList.tsx", "src/lib/date.ts"])
  await page.click("#filter")
  await page.getByText("仅看引用方", { exact: true }).click()
  assert.equal(await page.locator("#filter.active").count(), 1)
  await page.locator(".route button").last().click()
  assert.equal(await page.innerText("#details h2"), "date.ts")
  assert.equal(await page.locator("#filter.active").count(), 0)
})
