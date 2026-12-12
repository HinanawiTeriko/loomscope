const paths = {
  folder: "M3 6a2 2 0 0 1 2-2h5l2 3h7a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2ZM3 10h18",
  upload: "M3 16v3a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-3M12 15V3M7 8l5-5 5 5",
  down: "m6 9 6 6 6-6",
  right: "m9 6 6 6-6 6",
  fit: "M3 9V4h5m8 0h5v5m0 6v5h-5m-8 0H3v-5",
  reset: "M3 4v6h6M3.5 10a8.5 8.5 0 1 1 1 7",
  pause: "M8 5v14M16 5v14",
  play: "m6 4 13 8-13 8Z",
  add: "M4 12h16M12 4v16",
  minus: "M4 12h16",
  shield: "m12 3 8 3v6c0 4-3 7-8 10-5-3-8-6-8-10V6Zm-3 9 2 2 4-4",
  grip: "M4 10 1 13l3 3m16-6 3 3-3 3M9 5l3-3 3 3M9 19l3 3 3-3M2 13h20M12 2v20",
  graph: "M14 5a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0M7 18a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0m15 0a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0M5 15l5-8m3 0 5 8m-11 3h10",
  file: "M5 3h9l5 5v13H5ZM14 3v6h5M9 13h6m-6 4h4",
  panel: "M3 4h18v16H3ZM15 4v16",
  close: "m6 6 12 12M6 18 18 6",
  code: "m7 7-5 5 5 5m10-10 5 5-5 5M14 4l-4 16",
  copy: "M9 9h11v12H9ZM15 6V3H4v12h2",
  search: "M17 10a7 7 0 1 1-14 0 7 7 0 1 1 14 0Zm-2 5 6 6",
  filter: "M3 7h4m4 0h10M3 17h10m4 0h4M7 5h4v4H7Zm6 10h4v4h-4Z",
  pin: "m14 3 7 7-3 1-4 4v4L5 10h4l4-4Zm-5 12-6 6",
  arrow: "M5 12h14m-6-6 6 6-6 6",
  out: "M5 19 19 5M7 5h12v12",
  in: "M19 5 5 19M17 19H5V7",
}
export function icon(name) {
  const el = document.createElementNS("http://www.w3.org/2000/svg", "svg")
  el.setAttribute("viewBox", "0 0 24 24")
  el.setAttribute("aria-hidden", "true")
  el.classList.add("icon")
  const p = document.createElementNS(el.namespaceURI, "path")
  p.setAttribute("d", paths[name])
  el.append(p)
  return el
}
export function decorate(parent) {
  for (const el of parent.querySelectorAll("[data-icon]")) el.prepend(icon(el.dataset.icon))
}
export const $ = id => document.getElementById(id)
export function el(tag, cls, text) {
  const element = document.createElement(tag)
  if (cls) element.className = cls
  if (text !== undefined) element.textContent = text
  return element
}
