///|
test "C quoted includes prefer siblings; angle brackets search include roots" {
  let g = analyze_cpp({
    "src/main.c": "# include \"config.h\"\n#include <config.h>\n#include <stdio.h>\nint main(void) { return run(); }",
    "src/config.h": "",
    "include/config.h": "",
  })
  assert_eq(g.nodes[0].external, ["stdio.h"])
  assert_eq(g.nodes[0].kind, "entry")
  assert_eq(g.nodes[0].symbols.map(s => s.name), ["main"])
  assert_eq(g.edges.map(e => e.target), [1, 2])
}

///|
test "C++ declarations and relative header paths" {
  let g = analyze_cpp({
    "lib/src/v.cc": "#include \"../include/v.hpp\"\nnamespace math { double V::length() const {return 0;} }",
    "lib/include/v.hpp": "#pragma once\n#define MAX_SIZE 10\nnamespace math { struct V { double length() const; }; enum class Axis { X }; }",
  })
  assert_eq(g.edges.length(), 1)
  assert_eq(g.nodes[1].kind, "header")
  assert_eq(g.nodes[1].notes, ["math"])
  assert_eq(g.nodes[0].symbols[0].name, "length")
  assert_eq(g.nodes[1].symbols.map(s => s.name), [
    "MAX_SIZE", "V", "length", "Axis",
  ])
}

///|
test "C ignores commented includes, handles cycles and rejects root escape" {
  let g = analyze_cpp({
    "a.h": "/* #include <fake> */\n#include \"b.h\"\n#include \"../b.h\"",
    "b.h": "#include \"a.h\"\n// #include \"lost.h\"",
  })
  assert_eq(g.edges.length(), 2)
  assert_eq(g.nodes[0].external, ["../b.h"])
  assert_eq(g.nodes[1].external, [])
}

///|
test "C++ qualified calls and pointer calls are not declarations" {
  let g = analyze_cpp({
    "main.cpp": "double geometry::Vector::length() const { p->read(); return std::hypot(x, y); }",
  })
  assert_eq(g.nodes[0].symbols.map(s => s.name), ["length"])
}
