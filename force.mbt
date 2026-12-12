///|
/// Positions and velocities use world coordinates. Camera zoom and the
/// sidebar width are deliberately independent of the simulation.
priv struct Body {
  mut x : Double
  mut y : Double
  mut vx : Double
  mut vy : Double
  mut fixed : Bool
}

///|
pub struct Simulation {
  priv bodies : Array[Body]
  priv links : Array[(Int, Int)]
  priv xy : FixedArray[Double]
}

///|
fn decode_links(raw : String) -> Array[(Int, Int)] raise {
  @json.from_json(@json.parse(raw))
}

///|
pub fn layout(count : Int, raw : String) -> Simulation {
  let bodies = Array::makei(count, fn(i) {
    let theta = i.to_double() * 2.399963229728653
    let radius = 64.0 * i.to_double().sqrt()
    {
      x: 1.2 * radius * @math.cos(theta),
      y: radius * @math.sin(theta),
      vx: 0.0,
      vy: 0.0,
      fixed: false,
    }
  })
  let edges = decode_links(raw) catch { _ => [] }
  let links = edges.filter(fn(pair) {
    let (a, b) = pair
    a >= 0 && a < count && b >= 0 && b < count && a != b
  })
  { bodies, links, xy: FixedArray::make(count * 2, 0.0), }
}

///|
pub fn pin(sim : Simulation, i : Int, x : Double, y : Double) -> Unit {
  guard sim.bodies.get(i) is Some(p) else { return }
  p.x = x
  p.y = y
  p.vx = 0.0
  p.vy = 0.0
  p.fixed = true
}

///|
pub fn release_pin(sim : Simulation, i : Int) -> Unit {
  if sim.bodies.get(i) is Some(p) {
    p.fixed = false
  }
}

///|
fn impulse(a : Body, b : Body, dx : Double, dy : Double) -> Unit {
  a.vx += dx
  a.vy += dy
  b.vx -= dx
  b.vy -= dy
}

///|
fn step(sim : Simulation, heat : Double) -> Unit {
  let nodes = sim.bodies
  for i, a in nodes {
    for j in 0..<i {
      let b = nodes[j]
      let dx = a.x - b.x
      let dy = a.y - b.y
      let d2 = dx * dx + dy * dy
      if d2 < 0.001 {
        impulse(a, b, 3.0, 1.0)
        continue
      }
      let d = d2.sqrt()
      // Reserve a little extra horizontal clearance for file labels.
      let gap = 82.0 + 32.0 * dx.abs() / d
      let repel = 4900.0 / (d2 + 160.0) + @cmp.maximum(0.0, gap - d) * 0.17
      impulse(a, b, dx / d * repel, dy / d * repel)
    }
  }
  for link in sim.links {
    let a = nodes[link.0]
    let b = nodes[link.1]
    let dx = a.x - b.x
    let dy = a.y - b.y
    let d = (dx * dx + dy * dy + 0.01).sqrt()
    let spring = (124.0 - d) * 0.047 / d
    impulse(a, b, dx * spring, dy * spring)
  }
  for p in nodes {
    if p.fixed {
      p.vx = 0.0
      p.vy = 0.0
      continue
    }
    p.vx = (p.vx - 0.004 * p.x) * 0.75
    p.vy = (p.vy - 0.007 * p.y) * 0.75
    let speed = (p.vx * p.vx + p.vy * p.vy).sqrt()
    let scale = heat * 18.0 / @cmp.maximum(18.0, speed)
    p.x += p.vx * scale
    p.y += p.vy * scale
  }
}

///|
/// The renderer consumes a reused packed coordinate buffer per frame.
pub fn tick(sim : Simulation, steps : Int, heat : Double) -> FixedArray[Double] {
  for _ in 0..<steps {
    step(sim, heat)
  }
  for i, p in sim.bodies {
    sim.xy[i * 2] = p.x
    sim.xy[i * 2 + 1] = p.y
  }
  sim.xy
}
