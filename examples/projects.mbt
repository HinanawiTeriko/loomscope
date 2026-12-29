///|
/// A small in-memory project. The map keys are relative file paths.
#derive(ToJson)
pub struct Example {
  name : String
  tag : String
  demo : String
  files : Map[String, String]
}

///|
/// Fresh fixtures for each supported profile, in menu order.
/// Callers may edit the returned files without affecting later calls.
pub fn projects() -> Map[String, Example] {
  {
    "web": {
      name: "TypeScript / JavaScript",
      tag: "TS",
      demo: "paperplane",
      files: {
        "src/App.tsx": (
          #|import { useState } from "react"
          #|import { Sidebar } from "./components/Sidebar"
          #|import { Editor } from "./components/Editor"
          #|import { Toolbar } from "./components/Toolbar"
          #|import { useNotes } from "./hooks/useNotes"
          #|import "./app.css"
          #|
          #|export type ViewMode = "write" | "preview"
          #|
          #|export default function App() {
          #|  const { notes, save } = useNotes()
          #|  const [active, select] = useState(0)
          #|  const [mode, switchMode] = useState<ViewMode>("write")
          #|
          #|  return (
          #|    <main className="workspace">
          #|      <Sidebar notes={notes} onSelect={select} />
          #|      <section>
          #|        <Toolbar mode={mode} onChange={switchMode} />
          #|        <Editor note={notes[active]} mode={mode} onSave={save} />
          #|      </section>
          #|    </main>
          #|  )
          #|}
        ),
        "src/main.tsx": (
          #|import App from "./App"
          #|import { createRoot } from "react-dom/client"
          #|createRoot(document.body).render(<App />)
        ),
        "src/components/Sidebar.tsx": (
          #|import { NoteList } from "./NoteList"
          #|import { Search } from "./Search"
          #|import "./sidebar.css"
          #|export function Sidebar(props) { return <nav><Search /><NoteList {...props} /></nav> }
        ),
        "src/components/NoteList.tsx": (
          #|import { formatDate } from "../lib/date"
          #|export function NoteList({notes}) { return notes.map(n => <p>{formatDate(n.date)} {n.title}</p>) }
        ),
        "src/components/Search.tsx": (
          #|import { filter } from "../lib/search"
          #|export function Search() { return <input type="search" /> }
        ),
        "src/components/Editor.tsx": (
          #|import { Preview } from "./Preview"
          #|import { useDraft } from "../hooks/useDraft"
          #|import "./editor.css"
          #|export function Editor({note, mode}) { const body = useDraft(note); return mode === "write" ? <textarea value={body} /> : <Preview body={body} /> }
        ),
        "src/components/Preview.tsx": (
          #|import { render } from "../lib/markdown"
          #|export function Preview({ body }) { return <article>{render(body)}</article> }
        ),
        "src/components/Toolbar.tsx": (
          #|import { Button } from "./Button"
          #|export function Toolbar({mode, onChange}) { return <Button onClick={() => onChange(mode === "write" ? "preview" : "write")}>{mode}</Button> }
        ),
        "src/components/Button.tsx": "export function Button(props) { return <button {...props} /> }",
        "src/hooks/useNotes.ts": (
          #|import { read, write } from "../lib/storage"
          #|import type { Note } from "../types"
          #|export function useNotes() { return { notes: read() as Note[], save: write } }
        ),
        "src/hooks/useDraft.ts": (
          #|import type { Note } from "../types"
          #|export const useDraft = (note: Note) => note.body
        ),
        "src/lib/storage.ts": (
          #|import type { Note } from "../types"
          #|export const read = () => JSON.parse(localStorage.getItem("notes") ?? "[]")
          #|export const write = (notes: Note[]) => localStorage.setItem("notes", JSON.stringify(notes))
        ),
        "src/lib/search.ts": (
          #|import type { Note } from "../types"
          #|export const filter = (items: Note[], q: string) => items.filter(n => n.title.includes(q))
        ),
        "src/lib/date.ts": "export const formatDate = (date: Date) => date.toLocaleDateString()",
        "src/lib/markdown.ts": "export const render = (text: string) => text.trim()",
        "src/types.ts": "export interface Note { title: string; body: string; date: Date }",
        "src/app.css": (
          #|@import "./theme.css";
          #|.workspace { display: flex }
        ),
        "src/theme.css": ":root { color-scheme: light dark }",
        "src/components/sidebar.css": "nav { width: 250px }",
        "src/components/editor.css": "textarea { resize: none }",
        "tests/search.test.ts": (
          #|import { filter } from "../src/lib/search"
          #|console.assert(filter([], "notes").length === 0)
        ),
        "tests/markdown.test.ts": (
          #|import { render } from "../src/lib/markdown"
          #|console.assert(render("   ") === "")
        ),
      },
    },
    "java": {
      name: "Java",
      tag: "Ja",
      demo: "library",
      files: {
        "src/main/java/demo/Library.java": (
          #|package demo;
          #|
          #|import demo.model.Book;
          #|import demo.store.Catalog;
          #|import demo.store.MemoryCatalog;
          #|
          #|public class Library {
          #|    public static void main(String[] args) {
          #|        Catalog catalog = new MemoryCatalog();
          #|        catalog.add(new Book("Moonlight"));
          #|        System.out.println(catalog.size());
          #|    }
          #|}
        ),
        "src/main/java/demo/model/Book.java": (
          #|package demo.model;
          #|
          #|public record Book(String title) {}
        ),
        "src/main/java/demo/store/Catalog.java": (
          #|package demo.store;
          #|
          #|import demo.model.Book;
          #|
          #|public interface Catalog {
          #|    void add(Book book);
          #|    int size();
          #|}
        ),
        "src/main/java/demo/store/MemoryCatalog.java": (
          #|package demo.store;
          #|
          #|import demo.model.Book;
          #|import java.util.ArrayList;
          #|import java.util.List;
          #|
          #|public class MemoryCatalog implements Catalog {
          #|    private final List<Book> books = new ArrayList<>();
          #|    public void add(Book book) { books.add(book); }
          #|    public int size() { return books.size(); }
          #|}
        ),
        "src/test/java/demo/store/CatalogTest.java": (
          #|package demo.store;
          #|
          #|public class CatalogTest {
          #|    public void startsEmpty() {
          #|        assert new MemoryCatalog().size() == 0;
          #|    }
          #|}
        ),
      },
    },
    "python": {
      name: "Python",
      tag: "Py",
      demo: "bookshelf",
      files: {
        "main.py": (
          #|from library import Catalog
          #|from view import display
          #|
          #|def main():
          #|    display(Catalog().books())
          #|
          #|if __name__ == "__main__":
          #|    main()
        ),
        "library/__init__.py": "from .catalog import Catalog",
        "library/catalog.py": (
          #|from .db import read
          #|from .book import Book
          #|
          #|class Catalog:
          #|    def books(self):
          #|        return [Book(*r) for r in read()]
        ),
        "library/db.py": (
          #|import sqlite3
          #|
          #|def read():
          #|    return sqlite3.connect("db").execute("select * from books")
        ),
        "library/book.py": (
          #|from dataclasses import dataclass
          #|
          #|@dataclass
          #|class Book:
          #|    title: str
        ),
        "view.py": (
          #|from library.book import Book
          #|
          #|def display(books: list[Book]):
          #|    for book in books:
          #|        print(book.title)
        ),
        "tests/test_catalog.py": (
          #|from library import Catalog
          #|
          #|def test_books():
          #|    assert isinstance(Catalog().books(), list)
        ),
      },
    },
    "godot": {
      name: "Godot",
      tag: "Gd",
      demo: "starfall",
      files: {
        "project.godot": (
          #|[application]
          #|config/name="Starfall"
          #|run/main_scene="res://Sky.tscn"
        ),
        "Sky.tscn": (
          #|[gd_scene format=3]
          #|[ext_resource path="res://Star.tscn" type="PackedScene" id="1"]
          #|[ext_resource path="res://Sky.gd" type="Script" id="2"]
          #|[node name="Sky" type="Node2D"]
          #|script = ExtResource("2")
          #|[node name="Star" parent="." instance=ExtResource("1")]
          #|[node name="Timer" type="Timer" parent="."]
          #|[connection signal="timeout" from="Timer" to="." method="on_tick"]
        ),
        "Star.tscn": (
          #|[ext_resource type="Script" path="res://Star.gd" id="1"]
          #|[node name="Star" type="Node2D"]
          #|script = ExtResource("1")
        ),
        "Sky.gd": (
          #|extends Node2D
          #|func on_tick():
          #|    $Star.blink()
        ),
        "Star.gd": (
          #|extends Light
          #|func blink():
          #|    visible = !visible
        ),
        "Light.gd": (
          #|class_name Light
          #|extends Node2D
        ),
      },
    },
    "go": {
      name: "Go",
      tag: "Go",
      demo: "greeter",
      files: {
        "go.mod": (
          #|module example.org/greeter
          #|
          #|go 1.21
        ),
        "main.go": (
          #|package main
          #|
          #|import (
          #|    "fmt"
          #|    "example.org/greeter/message"
          #|)
          #|
          #|func main() {
          #|    fmt.Println(message.Hello("Moon"))
          #|}
        ),
        "message/hello.go": (
          #|package message
          #|
          #|func Hello(name string) string { return prefix + name }
        ),
        "message/format.go": (
          #|package message
          #|
          #|const prefix = "Hello, "
        ),
        "message/hello_test.go": (
          #|package message
          #|
          #|import "testing"
          #|
          #|func TestHello(t *testing.T) {
          #|    if Hello("Moon") != "Hello, Moon" { t.Fatal("unexpected greeting") }
          #|}
        ),
      },
    },
    "rust": {
      name: "Rust",
      tag: "Rs",
      demo: "compass",
      files: {
        "src/main.rs": (
          #|mod geo;
          #|mod display;
          #|
          #|fn main() {
          #|    display::print(geo::Point { x: 3, y: 4 });
          #|}
        ),
        "src/geo/mod.rs": (
          #|mod point;
          #|
          #|pub use self::point::Point;
        ),
        "src/geo/point.rs": (
          #|pub struct Point {
          #|    pub x: i32,
          #|    pub y: i32,
          #|}
          #|
          #|impl Point {
          #|    pub fn distance(&self) -> f64 {
          #|        f64::from(self.x * self.x + self.y * self.y).sqrt()
          #|    }
          #|}
        ),
        "src/display.rs": (
          #|use crate::geo::Point;
          #|
          #|pub fn print(p: Point) {
          #|    println!("{}", p.distance());
          #|}
        ),
      },
    },
    "cpp": {
      name: "C / C++",
      tag: "C+",
      demo: "vectors",
      files: {
        "src/main.cpp": (
          #|#include <iostream>
          #|#include <geometry/vector.hpp>
          #|
          #|int main() {
          #|    geometry::Vector v{3, 4};
          #|    std::cout << geometry::length(v) << std::endl;
          #|}
        ),
        "include/geometry/vector.hpp": (
          #|#pragma once
          #|#include "point.h"
          #|
          #|namespace geometry {
          #|    using Vector = Point;
          #|    double length(Vector v);
          #|}
        ),
        "include/geometry/point.h": (
          #|#pragma once
          #|
          #|typedef struct Point {
          #|    double x;
          #|    double y;
          #|} Point;
        ),
        "src/vector.cpp": (
          #|#include "geometry/vector.hpp"
          #|#include <cmath>
          #|
          #|namespace geometry {
          #|    double length(Vector v) { return std::hypot(v.x, v.y); }
          #|}
        ),
        "tests/point.c": (
          #|#include "geometry/point.h"
          #|
          #|int check_origin(void) {
          #|    Point p = {0, 0};
          #|    return p.x == 0 && p.y == 0;
          #|}
        ),
      },
    },
    "moonbit": {
      name: "MoonBit",
      tag: "Mb",
      demo: "atlas",
      files: {
        "moon.mod": (
          #|name = "demo/atlas"
          #|version = "0.1.0"
        ),
        "moon.pkg": "import { \"demo/atlas/geo\", \"moonbitlang/core/json\" }",
        "main.mbt": "fn main { println(@geo.distance(1, 4)) }",
        "geo/moon.pkg": "import { \"moonbitlang/core/math\" }",
        "geo/point.mbt": "pub struct Point { x : Int; y : Int }",
        "geo/distance.mbt": "pub fn distance(a : Int, b : Int) -> Int { (a-b).abs() }",
        "geo/geo_wbtest.mbt": "test \"distance\" { assert_eq(distance(1, 4), 3) }",
      },
    },
  }
}
