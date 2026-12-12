///|
test "symbol and filename matches outrank directory matches" {
  let index = search_index(
    (
      #|[["lib/book/util.py",[]],["Book.py",["Item","Book"]],["BookList.py",[]]]
    ),
  )
  assert_eq(search(index, " BOOK "), "[[1,1],[2,-1],[0,-1]]")
  assert_eq(search(index, "noresult"), "[]")
  assert_eq(search(index, "lib/book"), "[[0,-1]]")
}
