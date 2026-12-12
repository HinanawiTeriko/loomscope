///|
priv struct SearchEntry {
  path : String
  label : String
  symbols : Array[String]
}

///|
/// Normalize once, not per keystroke. Each entry has the same numeric
/// position as its node in the dependency graph.
pub struct SearchIndex {
  priv entries : Array[SearchEntry]
}

///|
fn decode_index(raw : String) -> Array[(String, Array[String])] raise {
  @json.from_json(@json.parse(raw))
}

///|
pub fn search_index(raw : String) -> SearchIndex {
  let records = decode_index(raw) catch { _ => [] }
  let entries = records.map(fn(record) {
    let path = record.0.to_lower()
    let symbols = record.1.map(name => name.to_lower())
    { path, label: basename(path), symbols, }
  })
  { entries, }
}

///|
/// Exact matches beat prefixes. Match full paths last, so folders
/// containing the query cannot crowd out a declaration or file name.
fn search_rank(entry : SearchEntry, query : String) -> (Int, Int) {
  if query == "" || entry.label == query {
    return (0, -1)
  }
  let mut rank = if entry.label.has_prefix(query) {
    2
  } else if entry.label.contains(query) {
    4
  } else if entry.path.contains(query) {
    6
  } else {
    7
  }
  let mut symbol = -1
  for i, name in entry.symbols {
    if name == query {
      return (1, i)
    }
    let score = if name.has_prefix(query) {
      3
    } else if name.contains(query) {
      5
    } else {
      continue
    }
    if score < rank {
      symbol = i
      rank = score
    }
  }
  (rank, symbol)
}

///|
pub fn search(index : SearchIndex, text : String) -> String {
  let query = text.trim().to_lower().to_owned()
  let found = []
  for id, entry in index.entries {
    let (rank, symbol) = search_rank(entry, query)
    if rank < 7 {
      found.push((rank, id, symbol))
    }
  }
  found.sort()
  found.map(hit => (hit.1, hit.2)).to_json().stringify()
}
