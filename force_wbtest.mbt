///|
test "spring links pull neighbours in, pins survive settling, collisions resolve" {
  let sim = layout(4, "[[0,1],[1,2],[0,77]]")
  assert_eq(sim.links.length(), 2)
  pin(sim, 0, 400.0, 80.0)
  pin(sim, 1, 400.0, 80.0)
  release_pin(sim, 1)
  let xy = tick(sim, 160, 0.8)
  assert_eq(xy[0], 400.0)
  assert_eq(xy[1], 80.0)
  assert_true(xy[2] < 390.0 && xy[2] > 150.0)
  release_pin(sim, 0)
  assert_true(tick(sim, 70, 1.0)[0] < 380.0)
}

///|
test "empty and disconnected layouts remain valid" {
  assert_eq(tick(layout(0, "[]"), 10, 1.0).length(), 0)
  let points = tick(layout(8, "[]"), 60, 1.0)
  for v in points {
    assert_true(v.abs() < 1000.0)
  }
}
