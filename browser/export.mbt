///|
#export_name("version")
pub fn version() -> String {
  @loomscope.version()
}

///|
#export_name("profile_for")
pub fn profile_for(path : String) -> String {
  @loomscope.profile_for(path)
}

///|
#export_name("analyze")
pub fn analyze(profile : String, raw : String) -> String {
  @loomscope.analyze(profile, raw)
}

///|
#export_name("layout")
pub fn layout(count : Int32, raw : String) -> @loomscope.Simulation {
  @loomscope.layout(count, raw)
}

///|
#export_name("pin")
pub fn pin(
  sim : @loomscope.Simulation,
  i : Int32,
  x : Double,
  y : Double,
) -> Unit {
  @loomscope.pin(sim, i, x, y)
}

///|
#export_name("release_pin")
pub fn release_pin(sim : @loomscope.Simulation, i : Int32) -> Unit {
  @loomscope.release_pin(sim, i)
}

///|
#export_name("tick")
pub fn tick(
  sim : @loomscope.Simulation,
  steps : Int32,
  heat : Double,
) -> FixedArray[Double] {
  @loomscope.tick(sim, steps, heat)
}

///|
#export_name("search_index")
pub fn search_index(raw : String) -> @loomscope.SearchIndex {
  @loomscope.search_index(raw)
}

///|
#export_name("search")
pub fn search(index : @loomscope.SearchIndex, text : String) -> String {
  @loomscope.search(index, text)
}

///|
#export_name("recommend")
pub fn recommend(paths : FixedArray[String]) -> String {
  @loomscope.recommend(paths[:])
}

///|
#export_name("network")
pub fn network(kinds : FixedArray[String], raw : String) -> @loomscope.Network {
  let edges : Array[(Int32, Int32)] = @json.from_json(@json.parse(raw)) catch {
    _ => []
  }
  @loomscope.Network::new(kinds.iter().to_array(), edges)
}

///|
#export_name("visible")
pub fn visible(
  net : @loomscope.Network,
  root : Int32,
  reverse : Bool,
  hidden : FixedArray[String],
) -> String {
  @json.to_json(net.visible(root, reverse, hidden[:])).stringify()
}

///|
#export_name("shortest_path")
pub fn shortest_path(
  net : @loomscope.Network,
  source : Int32,
  target : Int32,
) -> String {
  @json.to_json(net.shortest_path(source, target)).stringify()
}

///|
#export_name("projects")
pub fn projects() -> String {
  @json.to_json(@examples.projects()).stringify()
}
