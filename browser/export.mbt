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
