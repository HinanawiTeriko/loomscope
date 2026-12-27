///|
priv struct Token {
  value : String
  line : Int
  quoted : Bool
}

///|
/// Keep string literals distinct from identifiers so comments and example
/// strings cannot silently become dependency statements.
fn tokenize(
  source : String,
  hash_comments? : Bool = false,
  java? : Bool = false,
) -> Array[Token] {
  let chars = source.iter().to_array()
  let tokens = []
  let mut i = 0
  let mut line = 1
  fn peek(n : Int) -> Char {
    chars.get(i + n).unwrap_or('\u0000')
  }
  fn word(c : Char) -> Bool {
    c.is_ascii_alphabetic() ||
    c.is_ascii_digit() ||
    c == '_' ||
    c == '$' ||
    !c.is_ascii()
  }
  while i < chars.length() {
    let ch = chars[i]
    if ch.is_whitespace() {
      if ch == '\n' {
        line += 1
      }
      i += 1
      continue
    }
    if (hash_comments && ch == '#') ||
      (!hash_comments && ch == '/' && peek(1) == '/') {
      while i < chars.length() && chars[i] != '\n' {
        i += 1
      }
      continue
    }
    if !hash_comments && ch == '/' && peek(1) == '*' {
      i += 2
      while i < chars.length() && !(chars[i] == '*' && peek(1) == '/') {
        if chars[i] == '\n' {
          line += 1
        }
        i += 1
      }
      i += 2
      continue
    }
    let start = line
    let buf = StringBuilder()
    let quoted = ch == '"' || ch == '\'' || ch == '\u0060'
    if quoted {
      let triple = (hash_comments || (java && ch == '"')) &&
        peek(1) == ch &&
        peek(2) == ch
      let width = if triple { 3 } else { 1 }
      i += width
      while i < chars.length() {
        if chars[i] == ch && (!triple || (peek(1) == ch && peek(2) == ch)) {
          i += width
          break
        }
        if chars[i] == '\\' && i + 1 < chars.length() {
          i += 1
        }
        if chars[i] == '\n' {
          line += 1
        }
        buf.write_char(chars[i])
        i += 1
      }
    } else if word(ch) {
      while i < chars.length() && word(chars[i]) {
        buf.write_char(chars[i])
        i += 1
      }
    } else {
      buf.write_char(ch)
      i += 1
    }
    tokens.push({ value: buf.to_string(), line: start, quoted, })
  }
  tokens
}

///|
fn at(ts : Array[Token], i : Int) -> String {
  match ts.get(i) {
    Some({ value, quoted: false, .. }) => value
    _ => ""
  }
}

///|
fn literal(ts : Array[Token], i : Int) -> String? {
  match ts.get(i) {
    Some({ value, quoted: true, .. }) => Some(value)
    _ => None
  }
}

///|
fn extension(path : String) -> String {
  match basename(path).rev_find(".") {
    Some(pos) => basename(path)[pos + 1:].to_lower().to_owned()
    None => ""
  }
}

///|
fn identifier(s : String) -> Bool {
  guard s.get_char(0) is Some(c) else { return false }
  c.is_ascii_alphabetic() || c == '_' || c == '$' || !c.is_ascii()
}
