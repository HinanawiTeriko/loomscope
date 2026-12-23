///|
test "Java imports, generic base, interfaces and executable declarations" {
  let g = analyze_java({
    "Main.java": "package app; import api.Port; import java.util.List;\nclass Main extends Base<Item> implements Port, api.Close {\n Main() {} public static void main(String[] args) { run(); }\n}",
    "Base.java": "package app; class Base<T> {}",
    "Item.java": "package app; record Item(int n) {}",
    "Port.java": "package api; interface Port {}",
    "Close.java": "package api; interface Close {}",
  })
  let main = g.nodes[0]
  assert_eq(main.kind, "entry")
  assert_eq(main.notes, ["app"])
  assert_eq(main.external, ["java.util.List"])
  assert_eq(main.symbols.map(s => s.name), ["Main", "Main", "main"])
  assert_eq(main.symbols[2].line, 3)
  assert_eq(g.nodes[2].kind, "record")
  assert_eq(g.edges.length(), 4)
  assert_true(g.seen.contains((0, 1, "继承")))
  assert_true(g.seen.contains((0, 2, "引用")))
  assert_true(g.seen.contains((0, 3, "实现")))
  assert_true(g.seen.contains((0, 4, "实现")))
}

///|
test "Java wildcard imports only resolve referenced unambiguous types" {
  let g = analyze_java({
    "src/test/java/Spec.java": "import a.*; import b.*; import static util.C.make; class Spec { D d; E e; F f = make(); }",
    "a/D.java": "package a; class D {}",
    "b/D.java": "package b; class D {}",
    "a/E.java": "package a; enum E { OK }",
    "a/Unused.java": "package a; class Unused {}",
    "util/C.java": "package util; class C {}",
  })
  assert_eq(g.nodes[0].kind, "test")
  assert_eq(g.edges.length(), 2)
  assert_true(g.seen.contains((0, 5, "静态导入")))
  assert_true(g.seen.contains((0, 3, "引用")))
}

///|
test "Java skips comments, text blocks and ambiguous declarations" {
  let g = analyze_java({
    "View.java": "class View { /* A */ String s = \"\"\"\n\" A \"\n\"\"\"; B data; // A\n }",
    "A.java": "class A {}",
    "one/B.java": "class B {}",
    "two/B.java": "class B {}",
  })
  assert_eq(g.edges.length(), 0)
  assert_eq(profile_for("src/main/java/Main.java"), "java")
  assert_eq(profile_for("target/Main.java"), "")
}
