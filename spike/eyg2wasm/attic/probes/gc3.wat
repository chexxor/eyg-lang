(module
  (type $c (struct (field i32) (field i64)))
  (func (export "main") (result i32)
    (struct.get $c 0 (struct.new $c (i32.const 5) (i64.const 9))))
)
