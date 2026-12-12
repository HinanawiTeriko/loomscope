///|
test "Godot keeps the main scene, instance, script, signal and base class" {
  let g = analyze_godot({
    "game/project.godot": "config/name=\"Platform\"\nrun/main_scene=\"res://start.tscn\"",
    "game/start.tscn": "[ext_resource path=\"res://hero.gd\" id=\"1\"]\n[ext_resource path=\"res://item.tscn\" id=\"2\"]\n[node name=\"Hero\" type=\"Node2D\"]\nscript = ExtResource(\"1\")\n[node name=\"Item\" parent=\".\" instance=ExtResource(\"2\")]\n[connection signal=\"jump\" from=\".\" to=\".\" method=\"on_jump\"]",
    "game/item.tscn": "",
    "game/hero.gd": "extends Actor\nfunc on_jump(): pass\nvar item = preload(\"res://item.tscn\")",
    "game/actor.gd": "class_name Actor",
    "game/Npc.cs": "public partial class Npc : Entity {}",
    "game/Entity.cs": "class Entity {}",
  })
  assert_eq(g.edges.map(e => e.kind), [
    "主场景", "挂载脚本", "实例化", "继承", "加载", "继承",
  ])
  assert_eq(g.nodes[1].symbols.length(), 2)
  assert_eq(g.nodes[1].notes, [". · jump → on_jump"])
}
