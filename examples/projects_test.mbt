///|
test "every bundled project forms a navigable graph with valid endpoints" {
  let projects = @examples.projects()
  assert_eq(projects.length(), 8)
  for profile, project in projects {
    guard @loomscope.analyze_files(profile, project.files) is Some(g) else {
      fail(profile)
    }
    assert_eq(g.nodes.length(), project.files.length())
    assert_true(g.edges.length() >= g.nodes.length() - 1)
    let net = g.network()
    for edge in g.edges {
      assert_true(edge.source != edge.target)
      assert_eq(net.shortest_path(edge.source, edge.target).length(), 2)
      assert_true(project.files.contains(g.nodes[edge.source].path))
      assert_true(project.files.contains(g.nodes[edge.target].path))
    }
  }
}

///|
test "edits to one fixture never modify a subsequent demo" {
  let files = @examples.projects()["web"].files
  files["src/App.tsx"] = ""
  assert_true(@examples.projects()["web"].files["src/App.tsx"].length() > 0)
}
