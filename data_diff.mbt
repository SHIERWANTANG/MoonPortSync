///|
/// Pointers identify the source and target independently of sort order.
/// In keyed mode path is relative to a record, and row stores its printable ID.
#derive(ToJson)
pub(all) struct DataChange {
  path : String
  row : String?
  old_path : String
  new_path : String
  kind : String
  before : Json?
  after : Json?
  risk : Bool
  ignored : Bool
  selected : Bool
}

///|
/// Patch applies to the parsed baseline. Undo applies to exactly that result.
pub(all) struct DataReport {
  key : String
  ignore : Array[String]
  changes : Array[DataChange]
  merged : Json
  patch : Array[Json]
  undo : Array[Json]
}

///|
priv struct Plan {
  patterns : Array[Array[String]]
  keep : Map[Int32, Bool]
  changes : Array[DataChange]
  patch : Array[Json]
  undo : Array[Json]
}

///|
fn node_type(value : Json) -> String {
  match value {
    Array(_) => "array"
    Object(_) => "object"
    Number(_, ..) => "number"
    String(_) => "string"
    True | False => "boolean"
    Null => "null"
  }
}

///|
fn matches_rule(plan : Plan, path : String) -> Bool raise {
  if plan.patterns.is_empty() {
    return false
  }
  let parts = pointer_tokens(path)
  plan.patterns.any(pattern => {
    if pattern.length() > parts.length() {
      return false
    }
    for i, segment in pattern {
      if segment != "*" && segment != parts[i] {
        return false
      }
    }
    true
  })
}

///|
fn operation(path : String, source : Json?, target : Json?) -> Json {
  let op = if source is None {
    "add"
  } else if target is None {
    "remove"
  } else {
    "replace"
  }
  let fields : Map[String, Json] = {
    "op": Json::string(op),
    "path": Json::string(path),
  }
  if target is Some(value) {
    fields["value"] = value
  }
  Json::object(fields)
}

///|
/// Only disjoint edits reach this point. For an appended element old_path
/// is its actual insertion index after earlier choices, not the source index.
fn Plan::edit(
  self : Plan,
  a : Json?,
  b : Json?,
  path : String,
  old_path : String,
  new_path : String,
  row : String?,
) -> Json? raise {
  let kind = match (a, b) {
    (None, Some(_)) => "added"
    (Some(_), None) => "removed"
    (Some(x), Some(y)) =>
      if node_type(x) != node_type(y) {
        "type"
      } else if canonical(x) == canonical(y) {
        return a
      } else {
        "modified"
      }
    (None, None) => return None
  }
  let ignored = matches_rule(self, path)
  let selected = !ignored && !self.keep.contains(self.changes.length())
  self.changes.push({
    path,
    row,
    old_path,
    new_path,
    kind,
    before: a,
    after: b,
    risk: kind == "type" || kind == "removed",
    ignored,
    selected,
  })
  if selected {
    self.patch.push(operation(old_path, a, b))
    self.undo.push(operation(old_path, b, a))
    b
  } else {
    a
  }
}

///|
fn Plan::visit(
  self : Plan,
  a : Json?,
  b : Json?,
  path : String,
  old_path : String,
  new_path : String,
  row : String?,
  depth : Int32,
) -> Json? raise {
  if depth > 128 {
    raise Invalid("比较路径超过 128 层 " + path)
  }
  match (a, b) {
    (Some(Object(left)), Some(Object(right))) => {
      // Reserve output slots in source order. Traverse a separately sorted
      // list so edit indices, saved selections and patch order stay stable.
      let result = left.copy()
      for k, v in right {
        if !left.contains(k) {
          result[k] = v
        }
      }
      let keys = result.keys().to_array()
      keys.sort_by(lexical_compare)
      for k in keys {
        let tail = "/" + pointer_escape(k)
        if self.visit(
            left.get(k),
            right.get(k),
            path + tail,
            old_path + tail,
            new_path + tail,
            row,
            depth + 1,
          )
          is Some(value) {
          result[k] = value
        } else {
          result.remove(k)
        }
      }
      Some(Json::object(result))
    }
    (Some(Array(left)), Some(Array(right))) => {
      let result : Array[Json] = []
      let common = left.length().min(right.length())
      for i in 0..<common {
        let tail = "/" + i.to_string()
        result.push(
          self
          .visit(
            Some(left[i]),
            Some(right[i]),
            path + tail,
            old_path + tail,
            new_path + tail,
            row,
            depth + 1,
          )
          .unwrap(),
        )
      }
      let retained : Array[Json] = []
      for j in 0..<(left.length() - common) {
        let i = left.length() - j - 1
        let tail = "/" + i.to_string()
        if self.edit(
            Some(left[i]),
            None,
            path + tail,
            old_path + tail,
            new_path + tail,
            row,
          )
          is Some(value) {
          retained.push(value)
        }
      }
      result.append(retained.rev())
      for i in common..<right.length() {
        let tail = "/" + i.to_string()
        if self.edit(
            None,
            Some(right[i]),
            path + tail,
            old_path + "/" + result.length().to_string(),
            new_path + tail,
            row,
          )
          is Some(value) {
          result.push(value)
        }
      }
      Some(Json::array(result))
    }
    _ => self.edit(a, b, path, old_path, new_path, row)
  }
}

///|
priv struct RowIndex {
  keys : Array[String]
  positions : Map[String, Int32]
  labels : Array[String]
}

///|
fn index_rows(
  items : Array[Json],
  key : String,
  side : String,
) -> RowIndex raise {
  let index : RowIndex = { keys: [], positions: Map([]), labels: [], }
  for i, item in items {
    let value = match at_pointer(item, key) {
      Some(String(s)) if !s.trim().is_empty() => Json::string(s)
      Some(Number(_, ..) as n) => n
      _ =>
        raise Invalid(
          "\{side}第 \{i+1} 条记录缺少有效主键 \{key}，请使用非空字符串或数字",
        )
    }
    let id = canonical(value)
    let label = value.stringify()
    if index.positions.get(id) is Some(first) {
      raise Invalid(
        "\{side}主键 \{label} 重复，出现在第 \{first+1} 和第 \{i+1} 条记录",
      )
    }
    index.keys.push(id)
    index.positions[id] = i
    index.labels.push(label)
  }
  index
}

///|
/// Compare paired rows before removing any, then delete in descending order.
/// This keeps every address in the patch valid, even for a partial merge.
fn Plan::rows(self : Plan, a : Json, b : Json, key : String) -> Json raise {
  guard (a, b) is (Array(left), Array(right)) else {
    raise Invalid("按主键对齐需要两份顶层数组或表格")
  }
  let x = index_rows(left, key, "旧版")
  let y = index_rows(right, key, "新版")
  let values = left.copy()
  for i, id in x.keys {
    if y.positions.get(id) is Some(j) {
      values[i] = self
        .visit(
          Some(left[i]),
          Some(right[j]),
          "",
          "/\{i}",
          "/\{j}",
          Some(x.labels[i]),
          0,
        )
        .unwrap()
    }
  }
  let removed : Map[Int32, Bool] = Map([])
  for n in 0..<left.length() {
    let i = left.length() - 1 - n
    if !y.positions.contains(x.keys[i]) &&
      self.edit(Some(left[i]), None, "", "/\{i}", "", Some(x.labels[i])) is None {
      removed[i] = true
    }
  }
  let result : Array[Json] = []
  for i, value in values {
    if !removed.contains(i) {
      result.push(value)
    }
  }
  for j, id in y.keys {
    if !x.positions.contains(id) &&
      self.edit(
        None,
        Some(right[j]),
        "",
        "/\{result.length()}",
        "/\{j}",
        Some(y.labels[j]),
      )
      is Some(value) {
      result.push(value)
    }
  }
  Json::array(result)
}

///|
/// Compare documents, or align top-level records by a unique key pointer.
/// Each ignore rule matches a path prefix with * for one segment. In row
/// mode these paths start inside each paired row. Keep uses zero-based
/// change indices from a previous comparison of the same inputs and rules.
///
/// ```mbt check
/// test {
///   let r = @moonportsync.diff_data({ "a": 1, "b": 0 }, { "a": "1", "b": 2 }, ignore=[
///     "/b",
///   ])
///   json_inspect(r.merged, content={ "a": "1", "b": 0 })
///   assert_true(r.changes[0].risk)
/// }
/// ```
pub fn diff_data(
  old : Json,
  new : Json,
  key~ : String = "",
  ignore~ : Array[String] = [],
  keep~ : Array[Int32] = [],
) -> DataReport raise {
  let patterns : Array[Array[String]] = []
  for rule in ignore {
    if rule == "" {
      raise Invalid("忽略路径不能为空")
    }
    patterns.push(pointer_tokens(rule))
  }
  let plan : Plan = {
    patterns,
    keep: Map([]),
    changes: [],
    patch: [],
    undo: [],
  }
  for index in keep {
    plan.keep[index] = true
  }
  let merged = if key == "" {
    plan.visit(Some(old), Some(new), "", "", "", None, 0).unwrap()
  } else {
    let _ = pointer_tokens(key)
    plan.rows(old, new, key)
  }
  for index in keep {
    if index < 0 || index >= plan.changes.length() {
      raise Invalid("合并选择已失效，请重新比较")
    }
  }
  {
    key,
    ignore,
    changes: plan.changes,
    merged,
    patch: plan.patch,
    undo: plan.undo.rev(),
  }
}
