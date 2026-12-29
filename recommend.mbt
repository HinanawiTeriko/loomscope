///|
/// Recommend a profile from relative paths only. Prefer root manifests
/// with matching files, then use a stable order to resolve count ties.
pub fn recommend(paths : ArrayView[String]) -> String {
  let counts : Map[String, Int32] = Map([])
  let markers : Map[String, Bool] = Map([])
  for path in paths {
    let key = profile_for(path)
    if key != "" {
      counts[key] = counts.get(key).unwrap_or(0) + 1
    }
    let marker = match path {
      "project.godot" => "godot"
      "moon.mod" | "moon.mod.json" => "moonbit"
      "go.mod" => "go"
      "Cargo.toml" => "rust"
      "pom.xml" | "build.gradle" | "build.gradle.kts" => "java"
      "CMakeLists.txt" | "meson.build" => "cpp"
      "pyproject.toml" | "setup.py" => "python"
      "package.json" => "web"
      _ => continue
    }
    markers[marker] = true
  }
  for key in ["godot", "moonbit", "go", "rust", "java", "cpp", "python", "web"] {
    if markers.contains(key) && counts.contains(key) {
      return key
    }
  }
  let mut best = "web"
  for key in ["java", "python", "godot", "go", "rust", "cpp", "moonbit"] {
    if counts.get(key).unwrap_or(0) > counts.get(best).unwrap_or(0) {
      best = key
    }
  }
  best
}
