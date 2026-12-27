///|
test "Rust file modules, directory modules and super imports" {
  let g = analyze_rust({
    "src/lib.rs": "mod a; mod b;",
    "src/a.rs": "mod nested; use super::b::Item;",
    "src/a/nested.rs": "use super::super::b::Item;",
    "src/b/mod.rs": "pub struct Item;",
  })
  assert_true(g.seen.contains((0, 1, "声明模块")))
  assert_true(g.seen.contains((1, 2, "声明模块")))
  assert_true(g.seen.contains((1, 3, "使用模块")))
  assert_true(g.seen.contains((2, 3, "使用模块")))
}

///|
test "Rust grouped use, aliases and external crates" {
  let g = analyze_rust({
    "src/main.rs": "use crate::{a::Run as R, b::{Read, Write}}; use std::io;",
    "src/a.rs": "",
    "src/b.rs": "",
  })
  assert_eq(g.edges.length(), 2)
  assert_eq(g.nodes[0].external, ["std::io"])
}

///|
test "Rust lifetimes and raw strings do not swallow or invent declarations" {
  let g = analyze_rust({
    "lib.rs": "fn name<'a>(x: &'a str) -> &'a str {x}\nconst S: &str = r#\" \" mod ghost; \" \"#;\nmod real;",
    "real.rs": "pub trait Read {}",
  })
  assert_eq(g.nodes[0].external, [])
  assert_eq(g.nodes[0].symbols.map(s => s.name), ["name", "S", "real"])
  assert_eq(g.edges[0].line, 3)
}

///|
test "Rust checks parent symbols and ignores nested block comments" {
  let g = analyze_rust({
    "src/widget.rs": "use super::Shared; use crate::missing::Thing; /* outer /* inner */ mod ghost; */",
    "src/lib.rs": "pub struct Shared; mod widget;",
  })
  assert_eq(g.nodes[0].external, ["crate::missing::Thing"])
  assert_true(g.seen.contains((0, 1, "使用模块")))
}
