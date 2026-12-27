import { profile_for } from "./engine.js"
import { profiles } from "./examples.js"

// Fixed order for mixed folders, independent of browser enumeration order.
const markers = {
  godot: ["project.godot"],
  moonbit: ["moon.mod", "moon.mod.json"],
  go: ["go.mod"],
  rust: ["Cargo.toml"],
  java: ["pom.xml", "build.gradle", "build.gradle.kts"],
  cpp: ["CMakeLists.txt", "meson.build"],
  python: ["pyproject.toml", "setup.py"],
  web: ["package.json"],
}

export function folder(files) {
  const groups = Object.fromEntries(Object.keys(profiles).map(key => [key, []]))
  const name = files[0].webkitRelativePath.split("/")[0]
  const root = new Set()
  for (const file of files) {
    const path = file.webkitRelativePath.slice(name.length + 1)
    if (!path.includes("/")) root.add(path)
    const key = profile_for(path)
    if (key) groups[key].push({ path, file })
  }
  const preferred = Object.keys(markers).find(key =>
    groups[key].length && markers[key].some(path => root.has(path))
  ) ?? Object.keys(groups).sort((a, b) => groups[b].length - groups[a].length)[0]
  return { name, groups, preferred }
}

export async function readSources(project, profile, signal) {
  if (!project) return { sources: profiles[profile].files, skipped: 0 }
  const files = project.groups[profile].slice().sort((a, b) => a.path.localeCompare(b.path))
  const sources = Object.create(null)
  let skipped = 0, bytes = 0, count = 0
  for (const { path, file } of files) {
    signal.throwIfAborted()
    if (file.size > 512 * 1024 || bytes + file.size > 12 * 1024 ** 2 || count >= 600) {
      skipped++
      continue
    }
    try {
      const text = await file.text()
      if (text.includes("\0")) { skipped++; continue }
      sources[path] = text
      count++
      bytes += file.size
    } catch { skipped++ }
  }
  return { sources, skipped }
}

export function indexSources(profile, sources, signal) {
  signal.throwIfAborted()
  return new Promise((resolve, reject) => {
    const worker = new Worker("./worker.js", { type: "module" })
    const stop = () => {
      worker.terminate()
      reject(signal.reason)
    }
    signal.addEventListener("abort", stop, { once: true })
    worker.onerror = () => {
      worker.terminate()
      reject(new Error("分析器启动失败，请重新加载页面"))
    }
    worker.onmessage = ({ data }) => {
      worker.terminate()
      signal.removeEventListener("abort", stop)
      if (data.error) reject(new Error(data.error))
      else resolve(data)
    }
    worker.postMessage({ profile, sources })
  })
}
