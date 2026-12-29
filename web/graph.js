import { network, visible, layout, tick, pin, release_pin } from "./engine.js"
import { $, icon, el } from "./icons.js"

export const kinds = {
  header: ["头文件", "#16a793"],
  class: ["类", "#4888ee"], interface: ["接口", "#19ac98"],
  enum: ["枚举", "#f2a439"], record: ["记录", "#7b68cc"],
  entry: ["入口", "#7254e8"], component: ["组件", "#19ac98"],
  module: ["模块", "#4888ee"], style: ["样式", "#f2a439"], test: ["测试", "#e16c99"],
  package: ["包", "#16a793"], scene: ["场景", "#4485ef"],
  script: ["脚本", "#15a990"], resource: ["资源", "#ef9c39"],
}

export class GraphView {
  constructor() {
    this.canvas = $("graph")
    this.ctx = this.canvas.getContext("2d")
    this.hidden = new Set()
    this.nodes = []
    this.edges = []
    this.scale = 1
    this.selected = -1
    this.hover = -1
    this.paused = false
    this.heat = 0
    this.interact()
    new ResizeObserver(() => this.resize()).observe(this.canvas)
    $("fit").onclick = () => this.fit()
    $("reset").onclick = () => this.start()
    $("pause").onclick = () => this.pause(!this.paused)
    $("more").onclick = () => this.zoom(1.25)
    $("less").onclick = () => this.zoom(0.8)
    $("percent").onclick = () => this.zoom(1 / this.scale)
  }

  load({ nodes, edges }) {
    this.nodes = nodes.map((n, id) => ({
      ...n, id, links: new Set(), color: kinds[n.kind][1],
      x: 0, y: 0, pinned: false,
    }))
    this.edges = edges
    this.scope = null
    this.linksJSON = JSON.stringify(edges.map(e => [e.source, e.target]))
    this.network = network(nodes.map(n => n.kind), this.linksJSON)
    for (const e of edges) {
      this.nodes[e.source].links.add(e.target)
      this.nodes[e.target].links.add(e.source)
    }
    for (const n of this.nodes) n.r = 9 + Math.min(11, n.links.size * 1.75)
    this.drag = null
    const centrality = n => n.links.size + (n.kind === "entry" ? 0.5 : 0)
    this.selected = nodes.length ? this.nodes.reduce((a, b) => centrality(a) >= centrality(b) ? a : b).id : -1
    this.hover = -1
    this.canvas.title = ""
    $("legend").replaceChildren()
    for (const [key, [name, color]] of Object.entries(kinds)) {
      if (!nodes.some(n => n.kind === key)) continue
      const item = el("span", "", name)
      const dot = el("i", "dot")
      dot.style.setProperty("--color", color)
      item.prepend(dot)
      $("legend").append(item)
    }
    this.hidden.clear()
    this.filter()
    this.start()
  }

  filter() {
    const ids = new Set(JSON.parse(visible(this.network, this.scope?.root ?? -1,
      this.scope?.reverse ?? false, [...this.hidden])))
    for (const n of this.nodes) n.hidden = !ids.has(n.id)
    $("filter").title = this.scope
      ? this.nodes[this.scope.root].path + (this.scope.reverse ? " 的引用方" : " 的依赖")
      : "筛选节点"
    $("filter").classList.toggle("active", this.hidden.size > 0 || !!this.scope)
    $("filter").disabled = !this.nodes.length
    $("clearFilters").hidden = !this.nodes.length || this.nodes.some(n => !n.hidden)
    $("clearFilters").onclick = () => { this.scope = null; this.hidden.clear(); this.filter() }
    this.fit()
  }

  resize() {
    this.w = this.canvas.clientWidth
    this.h = this.canvas.clientHeight
    const portrait = this.h > this.w * 1.2
    if (portrait !== this.portrait) {
      this.portrait = portrait
      if (this.sim) this.step(0)
    }
    this.dpr = window.devicePixelRatio || 1
    this.canvas.width = this.w * this.dpr
    this.canvas.height = this.h * this.dpr
    this.fit()
  }

  pause(value) {
    this.paused = value
    $("pause").replaceChildren(icon(value ? "play" : "pause"))
    $("pause").title = value ? "继续布局" : "暂停布局"
    if (!value) this.run()
  }

  start() {
    cancelAnimationFrame(this.frame)
    for (const n of this.nodes) n.pinned = false
    this.onPin?.()
    this.sim = layout(this.nodes.length, this.linksJSON)
    this.heat = 1
    this.step(this.nodes.length > 200 ? 10 : 110)
    this.fit()
    this.autoFit = true
    this.pause(matchMedia("(prefers-reduced-motion: reduce)").matches)
  }

  step(steps) {
    const xy = tick(this.sim, steps, this.heat)
    for (const n of this.nodes) {
      n.x = xy[n.id * 2 + (this.portrait ? 1 : 0)]
      n.y = xy[n.id * 2 + (this.portrait ? 0 : 1)]
    }
  }

  run() {
    cancelAnimationFrame(this.frame)
    if (this.paused || this.heat < 0.012 || !this.nodes.length) return
    this.frame = requestAnimationFrame(() => {
      this.step(this.nodes.length > 200 ? 1 : 2)
      this.heat *= 0.976
      if (this.autoFit) this.fit()
      else this.draw()
      this.run()
    })
  }

  fit() {
    if (!this.w) return
    const visible = this.nodes.filter(n => !n.hidden)
    const xs = visible.map(n => n.x), ys = visible.map(n => n.y)
    if (xs.length) {
      const x0 = Math.min(...xs), x1 = Math.max(...xs)
      const y0 = Math.min(...ys), y1 = Math.max(...ys)
      this.scale = Math.max(0.05, Math.min(1.6, (this.w - 40) / (x1 - x0 + 142), (this.h - 142) / (y1 - y0 + 88)))
      this.ox = this.w / 2 - (x1 + x0) * this.scale / 2
      this.oy = this.h / 2 - (y1 + y0) * this.scale / 2 - 6
    }
    this.draw()
  }

  zoom(factor, x = this.w / 2, y = this.h / 2) {
    this.autoFit = false
    const k = Math.min(4, Math.max(0.04, this.scale * factor)) / this.scale
    this.ox = x - (x - this.ox) * k
    this.oy = y - (y - this.oy) * k
    this.scale *= k
    this.draw()
  }

  hit(x, y) {
    let hit = null
    let nearest = Infinity
    for (const n of this.nodes) {
      if (n.hidden) continue
      const d = Math.hypot(n.sx - x, n.sy - y)
      if (d < nearest && d < Math.max(n.radius + 5, 11)) {
        hit = n
        nearest = d
      }
    }
    return hit
  }

  navigate(id) {
    const n = this.nodes[id]
    if (!n) return
    if (n.hidden) {
      this.scope = null
      this.hidden.delete(n.kind)
      this.filter()
    }
    this.autoFit = false
    if (this.scale < 0.6) this.zoom(0.85 / this.scale)
    if (n.sx < 70 || n.sx > this.w - 70 || n.sy < 90 || n.sy > this.h - 90) {
      this.ox = this.w / 2 - this.scale * n.x
      this.oy = this.h / 2 - this.scale * n.y
    }
    this.onSelect(id)
  }

  unpin(id) {
    if (!this.nodes[id]?.pinned) return
    release_pin(this.sim, id)
    this.nodes[id].pinned = false
    this.heat = 0.75
    this.onPin?.()
    this.draw()
    this.run()
  }

  interact() {
    const c = this.canvas
    const position = e => {
      const rect = c.getBoundingClientRect()
      return [e.clientX - rect.left, e.clientY - rect.top]
    }
    c.addEventListener("wheel", e => {
      e.preventDefault()
      const delta = e.deltaY * (e.deltaMode === 1 ? 16 : 1)
      this.zoom(Math.exp(-delta * 0.0014), ...position(e))
    }, { passive: false })
    c.onpointerdown = e => {
      if (this.drag || e.button !== 0) return
      const [x, y] = position(e)
      const n = this.hit(x, y)
      this.autoFit = false
      this.drag = { pointer: e.pointerId, x, y, n, ox: this.ox, oy: this.oy, moving: false }
      c.setPointerCapture(e.pointerId)
      c.style.cursor = "grabbing"
    }
    c.onpointermove = e => {
      const [x, y] = position(e)
      const drag = this.drag
      if (!drag) {
        const n = this.hit(x, y)
        if ((n?.id ?? -1) === this.hover) return
        this.hover = n?.id ?? -1
        c.style.cursor = n ? "pointer" : "grab"
        c.title = n ? n.path + (n.pinned ? " · 双击解除固定" : "") : ""
        this.draw()
        return
      }
      if (e.pointerId !== drag.pointer) return
      const dx = x - drag.x, dy = y - drag.y
      if (!drag.moving && Math.hypot(dx, dy) < 4) return
      drag.moving = true
      const n = drag.n
      if (n) {
        n.x = (x - this.ox) / this.scale
        n.y = (y - this.oy) / this.scale
        n.pinned = true
        if (this.portrait) pin(this.sim, n.id, n.y, n.x)
        else pin(this.sim, n.id, n.x, n.y)
        this.onPin?.()
        this.heat = 0.85
        this.run()
      } else {
        this.ox = drag.ox + dx
        this.oy = drag.oy + dy
      }
      this.draw()
    }
    c.onpointerleave = () => {
      this.hover = -1
      this.draw()
    }
    c.onpointerup = e => {
      const drag = this.drag
      if (!drag || drag.pointer !== e.pointerId) return
      this.drag = null
      this.hover = -1
      c.style.cursor = "grab"
      if (drag.n && !drag.moving) this.onSelect(drag.n.id)
      this.draw()
    }
    c.onlostpointercapture = () => { this.drag = null; c.style.cursor = "grab" }
    c.ondblclick = e => this.unpin(this.hit(...position(e))?.id)
  }
  draw() {
    const ctx = this.ctx
    ctx.setTransform(this.dpr, 0, 0, this.dpr, 0, 0)
    ctx.clearRect(0, 0, this.w, this.h)
    $("percent").textContent = Math.round(this.scale * 100) + "%"
    ctx.globalAlpha = 1
    const active = this.hover >= 0 ? this.hover : this.selected
    const k = this.scale
    for (const n of this.nodes) {
      n.sx = this.ox + n.x * k
      n.sy = this.oy + n.y * k
      n.radius = n.r * Math.min(1.3, k)
    }
    for (const e of this.edges) {
      const a = this.nodes[e.source], b = this.nodes[e.target]
      if (a.hidden || b.hidden) continue
      const lit = a.id === active || b.id === active
      ctx.strokeStyle = ctx.fillStyle = lit ? "#9582f1" : "#bdc7da"
      ctx.globalAlpha = this.hover >= 0 && !lit ? 0.28 : 1
      ctx.lineWidth = lit ? 1.8 : 1.25
      const dx = b.sx - a.sx, dy = b.sy - a.sy
      const d = Math.hypot(dx, dy)
      if (d < a.radius + b.radius) continue
      const ux = dx / d, uy = dy / d
      const x = b.sx - ux * (b.radius + 4), y = b.sy - uy * (b.radius + 4)
      ctx.beginPath()
      ctx.moveTo(a.sx, a.sy)
      ctx.lineTo(x, y)
      ctx.stroke()
      if (d < 38) continue
      ctx.beginPath()
      ctx.moveTo(x, y)
      ctx.lineTo(x - 7 * ux + 3.5 * uy, y - 7 * uy - 3.5 * ux)
      ctx.lineTo(x - 7 * ux - 3.5 * uy, y - 7 * uy + 3.5 * ux)
      ctx.fill()
    }
    ctx.globalAlpha = 1
    const labels = []
    ctx.textAlign = "center"
    ctx.lineJoin = "round"
    for (const n of this.nodes) {
      if (n.hidden) continue
      const { sx: x, sy: y, radius: r, color } = n
      const selected = n.id === this.selected
      ctx.globalAlpha = this.hover >= 0 && this.hover !== n.id && !n.links.has(this.hover) ? 0.38 : 1
      function circle(size, fill, stroke, width = 1) {
        ctx.beginPath()
        ctx.arc(x, y, size, 0, Math.PI * 2)
        ctx.fillStyle = fill
        ctx.fill()
        ctx.strokeStyle = stroke
        ctx.lineWidth = width
        ctx.stroke()
      }
      if (n.id === active || selected) circle(r + 7, color + "24", color + "a0", 1.6)
      circle(r, color, "white", Math.min(2.4, r / 3))
      if (n.pinned) {
        ctx.fillStyle = "#fff"
        ctx.beginPath()
        ctx.arc(x, y, Math.min(4, r * 0.45), 0, 2 * Math.PI)
        ctx.fill()
      }
      if (k >= 0.42 || n.id === active || selected) labels.push(n)
    }
    const priority = n => (n.id === active ? 2000 : 0) + (n.id === this.selected ? 1000 : 0) + n.links.size
    labels.sort((a, b) => priority(b) - priority(a))
    const occupied = this.nodes.filter(n => !n.hidden).map(n => [n.sx, n.sy, n.radius, n.radius])
    for (const n of labels) {
      const { sx: x, sy: y, radius: r } = n
      const selected = n.id === this.selected
      const size = Math.max(11, Math.min(14, k * 14))
      ctx.font = (selected ? "700 " : "550 ") + size + "px system-ui,sans-serif"
      const label = n.label.length > 25 ? n.label.slice(0, 15) + "…" + n.label.slice(-8) : n.label
      const half = ctx.measureText(label).width / 2
      const base = y + r + size + (selected ? 8 : 4)
      const cy = base - size * 0.4
      if (x + half < 0 || x - half > this.w || base < 0 || cy > this.h) continue
      if (!selected && n.id !== active && occupied.some(([cx, oy, w, h]) =>
        Math.abs(x - cx) < half + w + 3 && Math.abs(cy - oy) < h + size * 0.55)) continue
      occupied.push([x, cy, half, size * 0.6])
      ctx.globalAlpha = this.hover >= 0 && this.hover !== n.id && !n.links.has(this.hover) ? 0.38 : 1
      ctx.strokeStyle = "#fafbfe"
      ctx.lineWidth = 5
      ctx.strokeText(label, x, base)
      ctx.fillStyle = selected ? "#583bd3" : "#374159"
      ctx.fillText(label, x, base)
      ctx.globalAlpha = 1
    }
  }
}
