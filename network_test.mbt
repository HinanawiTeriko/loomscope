///|
test "directed shortest path avoids longer routes, cycles and duplicate links" {
  let net = @loomscope.Network::new(["a", "b", "c", "d", "e"], [
    (0, 1),
    (1, 2),
    (2, 3),
    (0, 4),
    (4, 3),
    (1, 0),
    (0, 1),
    (1, 1),
  ])
  debug_inspect(net.shortest_path(0, 3), content="[0, 4, 3]")
  debug_inspect(net.shortest_path(3, 0), content="[]")
  debug_inspect(net.shortest_path(2, 2), content="[2]")
}

///|
test "reachability crosses hidden nodes in either direction" {
  let net = @loomscope.Network::new(["a", "b", "c", "a"], [(0, 1), (1, 2)])
  debug_inspect(net.visible(0, false, ["b"]), content="[0, 2]")
  debug_inspect(net.visible(1, true, []), content="[0, 1]")
  debug_inspect(net.visible(-1, false, ["a"]), content="[1, 2]")
  debug_inspect(net.visible(3, false, ["a"]), content="[]")
}

///|
test "out-of-range links and queries are safe" {
  let net = @loomscope.Network::new(["a"], [(-1, 0), (0, 1), (0, -1), (1, 0)])
  debug_inspect(net.shortest_path(-1, 0), content="[]")
  debug_inspect(net.shortest_path(0, 1), content="[]")
  debug_inspect(net.visible(1, true, []), content="[]")
  debug_inspect(net.visible(0, true, []), content="[0]")
}

///|
test "600-file import cycle terminates and preserves direction" {
  let files : Map[String, String] = Map([])
  for i in 0..<600 {
    files["f\{i}.js"] = "import './f\{(i+1)%600}.js'"
  }
  guard @loomscope.analyze_files("web", files) is Some(g) else {
    fail("js input")
  }
  assert_eq(g.nodes.length(), 600)
  assert_eq(g.edges.length(), 600)
  let net = g.network()
  let first = g.index["f0.js"]
  let last = g.index["f599.js"]
  assert_eq(net.shortest_path(first, last).length(), 600)
  assert_eq(net.shortest_path(last, first).length(), 2)
  assert_eq(net.visible(first, true, []).length(), 600)
}
