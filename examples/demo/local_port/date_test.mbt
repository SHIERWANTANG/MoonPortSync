// Toy v1 port: these passing tests intentionally retain the old expectations.

///|
test "date/non-padded" {
  // v1.0 local expectation: accept 2026-2-9.
  assert_true(@local_port.accepts_legacy_date("2026-2-9"))
}

// Further locations are illustrative maintenance records.

///|
test "date/leap" {
  assert_true(@local_port.accepts_legacy_date("2024-02-29"))
}

///|
test "date/legacy" {
  assert_true(@local_port.accepts_legacy_date("26-02-09"))
}

///|
test "date/name-only" {
  assert_true(@local_port.accepts_legacy_date("2026-02-30"))
}
