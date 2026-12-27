// Examples use the same analyzer as imported folders. No stored graph data.
const web = {
  "src/App.tsx": `import { useState } from "react"
import { Sidebar } from "./components/Sidebar"
import { Editor } from "./components/Editor"
import { Toolbar } from "./components/Toolbar"
import { useNotes } from "./hooks/useNotes"
import "./app.css"

export type ViewMode = "write" | "preview"

export default function App() {
  const { notes, save } = useNotes()
  const [active, select] = useState(0)
  const [mode, switchMode] = useState<ViewMode>("write")

  return (
    <main className="workspace">
      <Sidebar notes={notes} onSelect={select} />
      <section>
        <Toolbar mode={mode} onChange={switchMode} />
        <Editor note={notes[active]} mode={mode} onSave={save} />
      </section>
    </main>
  )
}`,
  "src/main.tsx": 'import App from "./App"\nimport { createRoot } from "react-dom/client"\ncreateRoot(document.body).render(<App />)',
  "src/components/Sidebar.tsx": 'import { NoteList } from "./NoteList"\nimport { Search } from "./Search"\nimport "./sidebar.css"\nexport function Sidebar(props) { return <nav><Search /><NoteList {...props} /></nav> }',
  "src/components/NoteList.tsx": 'import { formatDate } from "../lib/date"\nexport function NoteList({notes}) { return notes.map(n => <p>{formatDate(n.date)} {n.title}</p>) }',
  "src/components/Search.tsx": 'import { filter } from "../lib/search"\nexport function Search() { return <input type="search" /> }',
  "src/components/Editor.tsx": 'import { Preview } from "./Preview"\nimport { useDraft } from "../hooks/useDraft"\nimport "./editor.css"\nexport function Editor({note, mode}) { const body = useDraft(note); return mode === "write" ? <textarea value={body} /> : <Preview body={body} /> }',
  "src/components/Preview.tsx": 'import { render } from "../lib/markdown"\nexport function Preview({ body }) { return <article>{render(body)}</article> }',
  "src/components/Toolbar.tsx": 'import { Button } from "./Button"\nexport function Toolbar({mode, onChange}) { return <Button onClick={() => onChange(mode === "write" ? "preview" : "write")}>{mode}</Button> }',
  "src/components/Button.tsx": 'export function Button(props) { return <button {...props} /> }',
  "src/hooks/useNotes.ts": 'import { read, write } from "../lib/storage"\nimport type { Note } from "../types"\nexport function useNotes() { return { notes: read() as Note[], save: write } }',
  "src/hooks/useDraft.ts": 'import type { Note } from "../types"\nexport const useDraft = (note: Note) => note.body',
  "src/lib/storage.ts": 'import type { Note } from "../types"\nexport const read = () => JSON.parse(localStorage.getItem("notes") ?? "[]")\nexport const write = (notes: Note[]) => localStorage.setItem("notes", JSON.stringify(notes))',
  "src/lib/search.ts": 'import type { Note } from "../types"\nexport const filter = (items: Note[], q: string) => items.filter(n => n.title.includes(q))',
  "src/lib/date.ts": 'export const formatDate = (date: Date) => date.toLocaleDateString()',
  "src/lib/markdown.ts": 'export const render = (text: string) => text.trim()',
  "src/types.ts": 'export interface Note { title: string; body: string; date: Date }',
  "src/app.css": '@import "./theme.css";\n.workspace { display: flex }',
  "src/theme.css": ':root { color-scheme: light dark }',
  "src/components/sidebar.css": 'nav { width: 250px }',
  "src/components/editor.css": 'textarea { resize: none }',
  "tests/search.test.ts": 'import { filter } from "../src/lib/search"\nconsole.assert(filter([], "notes").length === 0)',
  "tests/markdown.test.ts": 'import { render } from "../src/lib/markdown"\nconsole.assert(render("   ") === "")',
}

const python = {
  "main.py": 'from library import Catalog\nfrom view import display\n\ndef main():\n    display(Catalog().books())\n\nif __name__ == "__main__":\n    main()',
  "library/__init__.py": 'from .catalog import Catalog',
  "library/catalog.py": 'from .db import read\nfrom .book import Book\n\nclass Catalog:\n    def books(self):\n        return [Book(*r) for r in read()]',
  "library/db.py": 'import sqlite3\n\ndef read():\n    return sqlite3.connect("db").execute("select * from books")',
  "library/book.py": 'from dataclasses import dataclass\n\n@dataclass\nclass Book:\n    title: str',
  "view.py": 'from library.book import Book\n\ndef display(books: list[Book]):\n    for book in books:\n        print(book.title)',
  "tests/test_catalog.py": 'from library import Catalog\n\ndef test_books():\n    assert isinstance(Catalog().books(), list)',
}

const godot = {
  "project.godot": '[application]\nconfig/name="Starfall"\nrun/main_scene="res://Sky.tscn"',
  "Sky.tscn": '[gd_scene format=3]\n[ext_resource path="res://Star.tscn" type="PackedScene" id="1"]\n[ext_resource path="res://Sky.gd" type="Script" id="2"]\n[node name="Sky" type="Node2D"]\nscript = ExtResource("2")\n[node name="Star" parent="." instance=ExtResource("1")]\n[node name="Timer" type="Timer" parent="."]\n[connection signal="timeout" from="Timer" to="." method="on_tick"]',
  "Star.tscn": '[ext_resource type="Script" path="res://Star.gd" id="1"]\n[node name="Star" type="Node2D"]\nscript = ExtResource("1")',
  "Sky.gd": 'extends Node2D\nfunc on_tick():\n    $Star.blink()',
  "Star.gd": 'extends Light\nfunc blink():\n    visible = !visible',
  "Light.gd": 'class_name Light\nextends Node2D',
}

const moonbit = {
  "moon.mod": 'name = "demo/atlas"\nversion = "0.1.0"',
  "moon.pkg": 'import { "demo/atlas/geo", "moonbitlang/core/json" }',
  "main.mbt": 'fn main { println(@geo.distance(1, 4)) }',
  "geo/moon.pkg": 'import { "moonbitlang/core/math" }',
  "geo/point.mbt": 'pub struct Point { x : Int; y : Int }',
  "geo/distance.mbt": 'pub fn distance(a : Int, b : Int) -> Int { (a-b).abs() }',
  "geo/geo_wbtest.mbt": 'test "distance" { assert_eq(distance(1, 4), 3) }',
}

const java = {
  "src/main/java/demo/Library.java": `package demo;

import demo.model.Book;
import demo.store.Catalog;
import demo.store.MemoryCatalog;

public class Library {
    public static void main(String[] args) {
        Catalog catalog = new MemoryCatalog();
        catalog.add(new Book("Moonlight"));
        System.out.println(catalog.size());
    }
}`,
  "src/main/java/demo/model/Book.java": "package demo.model;\n\npublic record Book(String title) {}",
  "src/main/java/demo/store/Catalog.java": `package demo.store;

import demo.model.Book;

public interface Catalog {
    void add(Book book);
    int size();
}`,
  "src/main/java/demo/store/MemoryCatalog.java": `package demo.store;

import demo.model.Book;
import java.util.ArrayList;
import java.util.List;

public class MemoryCatalog implements Catalog {
    private final List<Book> books = new ArrayList<>();
    public void add(Book book) { books.add(book); }
    public int size() { return books.size(); }
}`,
  "src/test/java/demo/store/CatalogTest.java": `package demo.store;

public class CatalogTest {
    public void startsEmpty() {
        assert new MemoryCatalog().size() == 0;
    }
}`,
}

const go = {
  "go.mod": "module example.org/greeter\n\ngo 1.21",
  "main.go": 'package main\n\nimport (\n    "fmt"\n    "example.org/greeter/message"\n)\n\nfunc main() {\n    fmt.Println(message.Hello("Moon"))\n}',
  "message/hello.go": 'package message\n\nfunc Hello(name string) string { return prefix + name }',
  "message/format.go": 'package message\n\nconst prefix = "Hello, "',
  "message/hello_test.go": 'package message\n\nimport "testing"\n\nfunc TestHello(t *testing.T) {\n    if Hello("Moon") != "Hello, Moon" { t.Fatal("unexpected greeting") }\n}',
}

const rust = {
  "src/main.rs": 'mod geo;\nmod display;\n\nfn main() {\n    display::print(geo::Point { x: 3, y: 4 });\n}',
  "src/geo/mod.rs": 'mod point;\n\npub use self::point::Point;',
  "src/geo/point.rs": 'pub struct Point {\n    pub x: i32,\n    pub y: i32,\n}\n\nimpl Point {\n    pub fn distance(&self) -> f64 {\n        f64::from(self.x * self.x + self.y * self.y).sqrt()\n    }\n}',
  "src/display.rs": 'use crate::geo::Point;\n\npub fn print(p: Point) {\n    println!("{}", p.distance());\n}',
}

const cpp = {
  "src/main.cpp": '#include <iostream>\n#include <geometry/vector.hpp>\n\nint main() {\n    geometry::Vector v{3, 4};\n    std::cout << geometry::length(v) << std::endl;\n}',
  "include/geometry/vector.hpp": '#pragma once\n#include "point.h"\n\nnamespace geometry {\n    using Vector = Point;\n    double length(Vector v);\n}',
  "include/geometry/point.h": '#pragma once\n\ntypedef struct Point {\n    double x;\n    double y;\n} Point;',
  "src/vector.cpp": '#include "geometry/vector.hpp"\n#include <cmath>\n\nnamespace geometry {\n    double length(Vector v) { return std::hypot(v.x, v.y); }\n}',
  "tests/point.c": '#include "geometry/point.h"\n\nint check_origin(void) {\n    Point p = {0, 0};\n    return p.x == 0 && p.y == 0;\n}',
}

export const profiles = {
  web: { name: "TypeScript / JavaScript", tag: "TS", demo: "paperplane", files: web },
  java: { name: "Java", tag: "Ja", demo: "library", files: java },
  python: { name: "Python", tag: "Py", demo: "bookshelf", files: python },
  godot: { name: "Godot", tag: "Gd", demo: "starfall", files: godot },
  go: { name: "Go", tag: "Go", demo: "greeter", files: go },
  rust: { name: "Rust", tag: "Rs", demo: "compass", files: rust },
  cpp: { name: "C / C++", tag: "C+", demo: "vectors", files: cpp },
  moonbit: { name: "MoonBit", tag: "Mb", demo: "atlas", files: moonbit },
}
