import { search, search_index } from "./engine.js"
import { $, el } from "./icons.js"
import { kinds } from "./graph.js"

export function setupSearch(view) {
  let index
  const input = $("query")
  const results = $("results")
  const filters = $("filters")
  function close() {
    filters.hidden = results.hidden = true
    $("filter").setAttribute("aria-expanded", "false")
  }
  function showMatches() {
    close()
    if (!view.nodes.length) return
    results.replaceChildren()
    index ??= search_index(JSON.stringify(view.nodes.map(n => [n.path, n.symbols.map(s => s.name)])))
    const matches = JSON.parse(search(index, input.value))
    for (const [id, symbolId] of matches.slice(0, 60)) {
      const n = view.nodes[id]
      const sym = n.symbols[symbolId]
      const row = el("button", "result")
      row.style.setProperty("--color", n.color)
      const label = el("div")
      label.append(el("strong", "", n.label), el("small", "", n.path + (sym ? " · " + sym.name : "")))
      row.append(el("i", "dot"), label)
      row.onclick = () => {
        view.navigate(n.id)
        input.value = ""
        input.blur()
        close()
      }
      results.append(row)
    }
    if (!matches.length) results.append(el("p", "", "没有匹配的文件或符号"))
    if (matches.length > 60) results.append(el("p", "", "只显示前 60 项，请缩小搜索范围"))
    results.hidden = false
  }
  function showFilters() {
    const open = filters.hidden
    close()
    if (!open) return
    filters.replaceChildren()
    const reset = el("button", "show-more", "全部显示")
    reset.onclick = () => {
      view.scope = null
      view.hidden.clear()
      view.filter()
      close()
    }
    filters.append(reset)
    for (const reverse of [false, true]) {
      const button = el("button", "show-more", reverse ? "仅看引用方" : "仅看依赖")
      button.title = view.nodes[view.selected].path
      button.setAttribute("aria-pressed", String(view.scope?.reverse === reverse && view.scope.root === view.selected))
      button.onclick = () => {
        view.scope = { root: view.selected, reverse }
        view.hidden.delete(view.nodes[view.selected].kind)
        view.filter()
        close()
      }
      filters.append(button)
    }
    for (const [key, [label, color]] of Object.entries(kinds)) {
      const count = view.nodes.filter(n => n.kind === key).length
      if (!count) continue
      const row = el("label")
      const check = el("input")
      check.type = "checkbox"
      check.checked = !view.hidden.has(key)
      row.style.setProperty("--color", color)
      row.append(check, el("i", "dot"), document.createTextNode(label), el("small", "", count))
      check.onchange = () => {
        if (check.checked) view.hidden.delete(key)
        else view.hidden.add(key)
        view.filter()
      }
      filters.append(row)
    }
    filters.hidden = false
    $("filter").setAttribute("aria-expanded", "true")
  }
  input.oninput = input.onfocus = input.onclick = showMatches
  $("filter").onclick = showFilters
  document.addEventListener("pointerdown", e => {
    if (!$("finder").contains(e.target)) close()
  })
  document.addEventListener("keydown", e => {
    if ($("preview").open) return
    if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "k") {
      e.preventDefault()
      input.focus()
      input.select()
      showMatches()
    }
    if (e.key === "Escape") {
      close()
      input.value = ""
      input.blur()
    }
    if (results.hidden) return
    if (e.key === "Enter" && e.target === input) results.querySelector("button")?.click()
    if (["ArrowDown", "ArrowUp"].includes(e.key)) {
      e.preventDefault()
      const list = [...results.querySelectorAll("button")]
      const index = list.indexOf(document.activeElement)
      const next = e.key === "ArrowDown" ? index + 1 : index - 1
      list[(next + list.length) % list.length]?.focus()
    }
  })
  return () => {
    index = null
    input.value = ""
    close()
  }
}
