import { setupSearch } from "./search.js"
import { Inspector } from "./details.js"
import { profiles } from "./examples.js"
import { $, decorate } from "./icons.js"
import { GraphView } from "./graph.js"
import { folder, readSources, indexSources } from "./project.js"

decorate(document)
const view = new GraphView()
const inspector = new Inspector(view)
const clearSearch = setupSearch(view)
let controller, imported
for (const [id, def] of Object.entries(profiles)) {
  $("profile").add(new Option(def.name, id))
  $("project").add(new Option(def.demo + " · " + def.name, id))
}
$("pick").onclick = () => $("files").click()
$("files").onchange = () => {
  if (!$("files").files.length) return
  imported = folder(Array.from($("files").files))
  $("files").value = ""
  $("project").querySelector('[value="local"]')?.remove()
  $("project").add(new Option(imported.name + " · 本地", "local"), 0)
  load(imported.preferred, true)
}
$("project").onchange = e => e.target.value === "local"
  ? load(imported.preferred, true) : load(e.target.value, false)
$("profile").onchange = e => load(e.target.value, $("project").value === "local")

function notice(message) {
  $("notice").hidden = !message
  $("notice").textContent = message
}

async function load(profile, local) {
  controller?.abort()
  clearSearch()
  controller = new AbortController()
  const { signal } = controller
  const config = profiles[profile]
  $("name").textContent = local ? imported.name : config.demo
  $("sample").hidden = local
  $("profile").value = profile
  $("project").value = local ? "local" : profile
  $("tag").textContent = config.tag
  $("typeName").textContent = config.name
  $("counts").textContent = "正在分析…"
  $("skipped").textContent = ""
  view.load({ nodes: [], edges: [] })
  inspector.set({ nodes: [] }, {}, profile)
  notice("正在分析 " + $("name").textContent + " …")
  try {
    const { sources, skipped } = await readSources(local ? imported : null, profile, signal)
    const data = await indexSources(profile, sources, signal)
    if (signal.aborted) return
    view.load(data)
    inspector.set(data, sources, profile)
    $("counts").textContent = data.nodes.length + " 个节点 · " + data.edges.length + " 条关系"
    $("skipped").textContent = skipped ? "已跳过 " + skipped + " 个文件" : ""
    $("skipped").title = "最多 600 个文件，单个 512 KiB，总计 12 MiB，跳过二进制和不可读文件"
    notice(data.nodes.length ? "" : "未找到可分析的 " + config.name + " 文件，请切换项目类型或重新导入文件夹。")
  } catch (err) {
    if (signal.aborted) return
    $("counts").textContent = "未完成"
    notice(err.message)
  }
}
load("web", false)
