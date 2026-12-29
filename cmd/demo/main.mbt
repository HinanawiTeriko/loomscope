///|
fn main {
  let files = { "main.py": "import helper", "helper.py": "def greet(): pass" }
  guard @loomscope.analyze_files("python", files) is Some(graph) else {
    abort("invalid project")
  }
  for edge in graph.edges {
    println(
      "\{graph.nodes[edge.source].path} -> \{graph.nodes[edge.target].path}",
    )
  }
}
