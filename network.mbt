///|
/// Immutable adjacency snapshot. Node ids match the input graph.
struct Network {
  kinds : Array[String]
  outgoing : Array[Array[Int32]]
  incoming : Array[Array[Int32]]
}

///|
pub fn Graph::network(self : Graph) -> Network {
  Network::new(
    self.nodes.map(n => n.kind),
    self.edges.map(e => (e.source, e.target)),
  )
}

///|
/// Build both directions once. Ignore links outside the snapshot.
pub fn Network::new(
  kinds : Array[String],
  links : Array[(Int32, Int32)],
) -> Network {
  let count = kinds.length()
  let outgoing = Array::makei(count, _ => [])
  let incoming = Array::makei(count, _ => [])
  for (a, b) in links {
    if a >= 0 && b >= 0 && a < count && b < count {
      outgoing[a].push(b)
      incoming[b].push(a)
    }
  }
  { kinds: kinds.copy(), outgoing, incoming, }
}

///|
/// Breadth-first predecessors, with the root as its own predecessor.
/// Mark at enqueue time so cycles and parallel edges do not duplicate work.
fn Network::parents(
  self : Network,
  root : Int32,
  reverse : Bool,
) -> Array[Int32] {
  let links = if reverse { self.incoming } else { self.outgoing }
  let parents = Array::make(links.length(), -1)
  if root < 0 || root >= links.length() {
    return parents
  }
  let queue = [root]
  parents[root] = root
  for i = 0; i < queue.length(); i = i + 1 {
    let current = queue[i]
    for next in links[current] {
      if parents[next] == -1 {
        parents[next] = current
        queue.push(next)
      }
    }
  }
  parents
}

///|
/// A shortest directed path including both endpoints, or [] if unreachable.
pub fn Network::shortest_path(
  self : Network,
  source : Int32,
  target : Int32,
) -> Array[Int32] {
  if target < 0 || target >= self.kinds.length() {
    return []
  }
  let parents = self.parents(source, false)
  if parents[target] == -1 {
    return []
  }
  let path = [target]
  let mut current = target
  while current != source {
    current = parents[current]
    path.push(current)
  }
  Array::makei(path.length(), i => path[path.length() - 1 - i])
}

///|
/// Filter by kind after traversing all edges, including hidden intermediates.
/// A negative root removes the reachability constraint.
pub fn Network::visible(
  self : Network,
  root : Int32,
  reverse : Bool,
  hidden : ArrayView[String],
) -> Array[Int32] {
  let parents = if root < 0 { None } else { Some(self.parents(root, reverse)) }
  let ids = []
  for id, kind in self.kinds {
    if parents is Some(p) && p[id] == -1 {
      continue
    }
    if !hidden.contains(kind) {
      ids.push(id)
    }
  }
  ids
}
