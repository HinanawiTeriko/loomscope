import { shortest_path } from "./engine.js"
import { $, el, icon } from "./icons.js"
import { kinds } from "./graph.js"

function preview(path, text, line = 0) {
  const block = $("source")
  $("filename").textContent = path
  const rows = text.split("\n")
  // Window very large files to keep pathological input from creating a huge DOM.
  const start = Math.max(0, Math.min(line - 100, rows.length - 2000))
  const end = Math.min(start + 2000, rows.length)
  block.replaceChildren()
  if (start > 0) block.append(el("div", "omitted", "… 已省略前 " + start + " 行"))
  for (let i = start; i < end; i++) {
    const row = el("div", i + 1 === line ? "current" : "", rows[i])
    row.prepend(el("span", "", i + 1))
    block.append(row)
  }
  if (end < rows.length) block.append(el("div", "omitted", "… 其余 " + (rows.length - end) + " 行已省略"))
  $("preview").showModal()
  block.scrollTop = 0
  block.scrollLeft = 0
  block.querySelector(".current")?.scrollIntoView({ block: "center" })
}

function section(title, count, glyph) {
  const group = el("section", "detail-group")
  const heading = el("h3", "", title)
  if (glyph) heading.prepend(icon(glyph))
  heading.append(el("small", "", count))
  group.append(heading)
  $("details").append(group)
  return group
}

function showList(title, values, make, glyph) {
  if (!values.length) return
  const group = section(title, values.length, glyph)
  let cursor = 0
  const more = el("button", "show-more")
  const append = () => {
    const limit = Math.min(values.length, cursor + 8)
    more.remove()
    while (cursor < limit) group.append(make(values[cursor++]))
    if (cursor < values.length) {
      more.textContent = "继续展开（剩余 " + (values.length - cursor) + "）"
      group.append(more)
    }
  }
  more.onclick = append
  append()
}

export class Inspector {
  constructor(view) {
    this.view = view
    view.onSelect = id => this.select(id)
    view.onPin = () => { $("unpin").hidden = !view.nodes[view.selected]?.pinned }
    $("unpin").onclick = () => view.unpin(view.selected)
    $("dismiss").onclick = () => this.toggle(false)
    $("reopen").onclick = () => this.toggle(true)
    $("closeCode").onclick = () => $("preview").close()
    $("preview").onclick = e => {
      if (e.target === $("preview")) $("preview").close()
    }
  }

  toggle(open) {
    $("inspector").hidden = !open
    $("reopen").hidden = open || this.view.selected < 0
  }

  set(data, sources, profile) {
    this.sources = sources
    this.sections = data.sections
    this.profile = profile
    $("details").replaceChildren()
    if (!data.nodes.length) return this.toggle(false)
    this.select(this.view.selected, !matchMedia("(max-width: 760px)").matches)
  }

  select(id, open = true) {
    const view = this.view
    const n = view.nodes[id]
    if (!n) return
    view.selected = id
    view.onPin()
    this.toggle(open)
    view.draw()
    const details = $("details")
    details.replaceChildren()
    details.style.setProperty("--color", n.color)
    const top = el("section", "summary")
    const title = el("div", "file-title")
    const badge = el("span", "file-icon")
    badge.append(icon("file"))
    title.append(badge, el("h2", "", n.label))
    const path = el("div", "path")
    const copy = el("button", "copy")
    copy.title = "复制相对路径"
    copy.append(icon("copy"))
    copy.onclick = async () => {
      try {
        await navigator.clipboard.writeText(n.path)
        copy.textContent = "已复制"
        setTimeout(() => copy.replaceChildren(icon("copy")), 1200)
      } catch { copy.textContent = "复制失败" }
    }
    path.append(el("span", "", n.path), copy)
    const tags = el("div", "tags")
    tags.append(el("span", "kind", kinds[n.kind][0]), el("span", "", n.language))
    const source = el("button", "source-button", "查看源码")
    source.prepend(icon("code"))
    source.onclick = () => preview(n.path, this.sources[n.path])
    tags.append(source)
    const outgoing = view.edges.filter(e => e.source === id)
    const incoming = view.edges.filter(e => e.target === id)
    const stats = el("div", "stats")
    for (const [value, label] of [[n.lines, "代码行"], [outgoing.length, "依赖"], [incoming.length, "被引用"]]) {
      const item = el("div", "", label)
      item.prepend(el("strong", "", value))
      stats.append(item)
    }
    top.append(title, path, tags, stats)
    details.append(top)
    if (view.nodes.length > 1) {
      const target = el("select", "route-target")
      target.setAttribute("aria-label", "最短依赖路径")
      target.add(new Option("查找到其他文件的最短依赖路径", ""))
      for (const other of view.nodes) {
        if (other.id !== id) target.add(new Option(other.path, other.id))
      }
      const route = el("div", "route")
      route.setAttribute("aria-live", "polite")
      target.onchange = () => {
        route.replaceChildren()
        if (!target.value) return
        const ids = JSON.parse(shortest_path(view.network, id, Number(target.value)))
        if (!ids.length) route.textContent = "没有通往该文件的依赖路径"
        for (const step of ids) {
          const link = el("button", "", view.nodes[step].path)
          link.onclick = () => view.navigate(step)
          if (route.childNodes.length) route.append(" → ")
          route.append(link)
        }
      }
      top.append(target, route)
    }
    const sections = this.sections[id]
    showList(sections.notes, n.notes, note => el("p", "note", note))
    showList(sections.symbols, n.symbols, sym => {
      const row = el("button", "detail-row symbol")
      row.append(el("span", "role", sym.role), el("span", "item-name", sym.name), el("small", "", "L" + sym.line))
      row.title = sym.name + " · 跳转到第 " + sym.line + " 行"
      row.onclick = () => preview(n.path, this.sources[n.path], sym.line)
      return row
    }, "code")
    const links = (edges, reverse) => {
      const heading = reverse ? "被引用" : ({
        go: "包与源码依赖",
        rust: "模块依赖",
        cpp: "头文件依赖",
        godot: "场景与脚本关系", moonbit: "包与文件关系", python: "导入模块", java: "类型依赖", web: "文件依赖",
      })[this.profile]
      showList(heading, edges, edge => {
        const other = view.nodes[reverse ? edge.source : edge.target]
        const row = el("button", "detail-row")
        row.style.setProperty("--color", other.color)
        row.append(el("i", "dot"), el("span", "item-name", other.label))
        if (edge.kind !== "导入" || this.profile === "java") row.append(el("small", "", edge.kind))
        row.append(icon("right"))
        row.title = other.path + " · " + edge.kind + " · L" + edge.line
        row.onclick = () => view.navigate(other.id)
        return row
      }, reverse ? "in" : "out")
    }
    links(outgoing, false)
    links(incoming, true)
    showList(sections.external, n.external, name => el("p", "note", name))
    details.scrollTop = 0
  }
}
