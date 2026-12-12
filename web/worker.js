import { analyze } from "./engine.js"

self.onmessage = ({ data: { profile, sources } }) => {
  try {
    self.postMessage(JSON.parse(analyze(profile, JSON.stringify(sources))))
  } catch {
    self.postMessage({ error: "分析未完成，请尝试较小的源码目录" })
  }
}
