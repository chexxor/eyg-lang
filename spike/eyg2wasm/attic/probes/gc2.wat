(module
  (type $cell (struct (field i32) (field i64)))
  (func (export "main") (result i32)
    (local $c (ref $cell))
    (local.set $c (struct.new $cell (i32.const 7) (i64.const 42)))
    (struct.get $cell 0 (local.get $c))))
