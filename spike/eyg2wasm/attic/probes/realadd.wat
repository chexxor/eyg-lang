(module
  (memory (export "mem") 1)
  (global $arena (mut i32) (i32.const 64))
  (func $mk_int (param $v i64) (result i32)
    (local $p i32)
    (local.set $p (global.get $arena))
    (global.set $arena (i32.add (global.get $arena) (i32.const 16)))
    (i32.store (local.get $p) (i32.const 0))      ;; tag = int
    (i64.store (local.get $p) (local.get $v))
    (local.get $p))
  (func $add (param $a i32) (param $b i32) (result i32)
    (call $mk_int
      (i64.add
        (i64.load (local.get $a))
        (i64.load (local.get $b)))))
  (func (export "main") (result i32)
    (call $add (call $mk_int (i64.const 1)) (call $mk_int (i64.const 2))))
)
