///|
fn patch_index(token : String, length : Int32, inserting : Bool) -> Int32 raise {
  if token == "-" && inserting {
    return length
  }
  if token == "" || (token.length() > 1 && token.has_prefix("0")) {
    raise Invalid("无效数组下标 " + token)
  }
  for c in token {
    if c < '0' || c > '9' {
      raise Invalid("无效数组下标 " + token)
    }
  }
  let i = @string.parse_int(token) catch {
    _ => raise Invalid("下标超出范围")
  }
  if i < 0 || i > length || (i == length && !inserting) {
    raise Invalid("下标超出范围 " + token)
  }
  i
}

///|
fn apply_operation(root : Json, operation : Json) -> Json raise {
  guard operation is Object(_) else {
    raise Invalid("补丁步骤必须是对象")
  }
  guard field(operation, "op") is Some(String(op)) && !op.trim().is_empty() else {
    raise Invalid("缺少非空字符串 op")
  }
  guard ["test", "add", "remove", "replace"].contains(op) else {
    raise Invalid("暂不支持操作 " + op)
  }
  guard field(operation, "path") is Some(String(path)) else {
    raise Invalid("缺少字符串 path")
  }
  let value = match (op, field(operation, "value")) {
    ("remove", _) => Json::null()
    (_, Some(value)) => value
    _ => raise Invalid("缺少 value")
  }
  if path != "" && !path.has_prefix("/") {
    raise Invalid("路径必须以 / 开头，根节点使用空字符串")
  }
  let tokens = pointer_tokens(path) catch {
    _ => raise Invalid("路径转义无效，请用 ~0 表示 ~、~1 表示 /")
  }
  if op == "test" {
    if at_pointer(root, path).map(canonical) != Some(canonical(value)) {
      raise Invalid("原值校验失败 " + path)
    }
    return root
  }
  guard tokens.pop() is Some(last) else {
    if op == "remove" {
      raise Invalid("不能删除整个 JSON 文档")
    }
    return value
  }
  let mut parent = root
  for segment in tokens {
    guard child(parent, segment) is Some(next) else {
      raise Invalid("找不到父节点 " + path)
    }
    parent = next
  }
  match parent {
    Object(obj) => {
      if op != "add" && !obj.contains(last) {
        raise Invalid("找不到目标字段 " + path)
      }
      if op == "remove" {
        obj.remove(last)
      } else {
        obj[last] = value
      }
    }
    Array(items) => {
      let i = patch_index(last, items.length(), op == "add")
      match op {
        "add" => items.insert(i, value)
        "remove" => ignore(items.remove(i))
        _ => items[i] = value
      }
    }
    _ => raise Invalid("父节点不是对象或数组 " + path)
  }
  root
}

///|
/// Apply add, remove, replace and test operations in order on private copies.
/// No partial result is returned on failure. Root removal is not supported.
///
/// ```mbt check
/// test {
///   let v = @moonportsync.apply_data_patch([1], [
///     { "op": "add", "path": "/-", "value": 2 },
///   ])
///   json_inspect(v, content=[1, 2])
/// }
/// ```
pub fn apply_data_patch(source : Json, patch : Json) -> Json raise {
  // A patch value can be edited again by a later operation. A single
  // round-trip per document also breaks aliasing inside caller-built trees.
  guard parse_json(patch.stringify()) is Array(steps) else {
    raise Invalid("补丁必须是 JSON 操作数组")
  }
  let mut root = parse_json(source.stringify())
  for i, step in steps {
    root = apply_operation(root, step) catch {
      e => raise Invalid("第 \{i+1} 步 · " + e.to_string())
    }
  }
  root
}
