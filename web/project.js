import { profile_for } from "./engine.js"
import { profiles } from "./examples.js"

export function folder(files) {
  const groups = Object.fromEntries(Object.keys(profiles).map(key => [key, []]))
  const name = files[0].webkitRelativePath.split("/")[0]
  let preferred, javaBuild = false
  let cargo = false
  for (const file of files) {
    const path = file.webkitRelativePath.slice(name.length + 1)
    if (["pom.xml", "build.gradle", "build.gradle.kts"].includes(path)) javaBuild = true
    if (path === "Cargo.toml") cargo = true
    const key = profile_for(path)
    if (!key) continue
    groups[key].push({ path, file })
    if (path === "go.mod") preferred = "go"
    if (path === "project.godot" || /^moon\.mod(\.json)?$/.test(path)) preferred = key
  }
  if (cargo && groups.rust.length) preferred ??= "rust"
  if (javaBuild && groups.java.length) preferred ??= "java"
  preferred ??= Object.keys(groups).sort((a, b) => groups[b].length - groups[a].length)[0]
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
