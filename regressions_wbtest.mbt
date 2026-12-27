///|
test "web rejects member calls and computed module specifiers" {
  let g = analyze_web({
    "app.test.ts": "client.require('./wrong'); import('./wrong' + ext); import('./ok.js?raw');",
    "wrong.ts": "",
    "ok.ts": "",
  })
  assert_eq(g.edges.map(e => e.target), [2])
  assert_eq(g.nodes[0].kind, "test")
}

///|
test "web maps emitted ESM and CommonJS filenames to TS source" {
  let g = analyze_web({
    "app.ts": "export * from './one.mjs'; require('./two.cjs')",
    "one.mts": "",
    "two.cts": "",
  })
  assert_eq(g.edges.length(), 2)
}

///|
test "Python explicit line joins preserve source lines" {
  let g = analyze_python({
    "run.py": "from utils import a, \\\r\n b\ndef main(): pass",
    "utils/a.py": "",
    "utils/b.py": "",
  })
  assert_eq(g.edges.length(), 2)
  assert_eq(g.nodes[0].symbols[0].line, 3)
}

///|
test "Python prefers a regular package over a sibling module" {
  let g = analyze_python({
    "main.py": "import lib",
    "lib.py": "",
    "lib/__init__.py": "",
  })
  assert_eq(g.edges[0].target, 2)
}

///|
test "MoonBit excludes anonymous callbacks and function types from declarations" {
  let g = analyze_moonbit({
    "lib.mbt": "fn work() -> Unit { let f = fn(x) { x }; ignore(f) }",
  })
  assert_eq(g.nodes[0].symbols.map(s => s.name), ["work"])
}

///|
test "MoonBit resolves legacy JSON aliases with only path keys" {
  let g = analyze_moonbit({
    "moon.mod": "name = \"demo/core\"",
    "moon.pkg.json": "{\"import\":[{\"path\":\"demo/core/util\",\"alias\":\"short\"}]}",
    "util/moon.pkg": "",
  })
  assert_true(g.seen.contains((1, 2, "导入包")))
  assert_eq(g.nodes[1].external, [])
}

///|
test "Java qualified wildcards do not cover subpackages" {
  let g = analyze_java({
    "App.java": "import com.example.*; class App {}",
    "Item.java": "package com.example.deep; class Item {}",
  })
  assert_eq(g.nodes[0].external, ["com.example.*"])
}

///|
test "Java nested type imports resolve their owning file" {
  let g = analyze_java({
    "App.java": "import lib.Outer.Inner; class App extends Inner {}",
    "Outer.java": "package lib; class Outer { static class Inner {} }",
  })
  assert_true(g.seen.contains((0, 1, "继承")))
}

///|
test "Godot resolves main scene UID and ignores stale paths when a UID matches" {
  let g = analyze_godot({
    "project.godot": "run/main_scene=\"uid://start\"",
    "start.tscn": "[gd_scene format=3 uid=\"uid://start\"]\n[ext_resource type=\"PackedScene\" uid=\"uid://child\" path=\"res://old.tscn\" id=\"1\"]\n[node name=\"Kid\" instance=ExtResource(\"1\")]",
    "kid.tscn": "[gd_scene uid=\"uid://child\"]",
  })
  assert_true(g.seen.contains((0, 1, "主场景")))
  assert_true(g.seen.contains((1, 2, "实例化")))
}

///|
test "Godot class names stay within sibling projects" {
  let g = analyze_godot({
    "one/project.godot": "",
    "one/player.gd": "extends Actor",
    "one/base.gd": "class_name Actor",
    "two/project.godot": "",
    "two/base.gd": "class_name Actor",
  })
  assert_true(g.seen.contains((1, 2, "继承")))
}

///|
test "Python exception chaining does not consume next-line imports" {
  let g = analyze_python({
    "main.py": "raise ValueError() from err\nimport service",
    "service.py": "",
  })
  assert_eq(g.edges.length(), 1)
}

///|
test "Web prefers sibling files over directory indexes" {
  let g = analyze_web({
    "app.ts": "import './util'",
    "util/index.ts": "",
    "util.js": "",
  })
  assert_eq(g.edges[0].target, 2)
}

///|
test "Godot script preloads resolve UIDs but not duplicate or foreign IDs" {
  let g = analyze_godot({
    "a/project.godot": "",
    "a/scene.tscn": "[gd_scene uid=\"uid://same\"]",
    "a/run.gd": "var s = preload(\"uid://same\")\nvar b = load(\"uid://dup\")",
    "b/project.godot": "",
    "b/scene.tscn": "[gd_scene uid=\"uid://same\"]",
    "a/x.tres": "[gd_resource uid=\"uid://dup\"]",
    "a/y.tres": "[gd_resource uid=\"uid://dup\"]",
  })
  assert_eq(g.edges.map(e => e.target), [1])
  assert_eq(g.nodes[2].external, ["uid://dup"])
}

///|
test "Godot UID lookup falls back to path if the resource is missing a header" {
  let g = analyze_godot({
    "game.tscn": "[ext_resource type=\"Script\" uid=\"uid://gone\" path=\"res://script.gd\" id=\"1\"]\nscript = ExtResource(\"1\")",
    "script.gd": "extends Node",
  })
  assert_true(g.seen.contains((0, 1, "挂载脚本")))
}
