(module
  (type $cell (struct (field i32) (field i64) (field (ref null $cell))))
  (func $mk (param i32) (result (ref $cell))
    (struct.new $cell (local.get 0) (i64.const 7) (ref.null $cell)))
  (func (export "main") (result i32)
    (local $c (ref $cell))
    (local.set $c (call $mk (i32.const 3)))
    (struct.get $cell 0 (local.get $c))))
