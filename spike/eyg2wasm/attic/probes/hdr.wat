(module
  (memory (export "mem") 1)
  (global $arena (mut i32) (i32.const 64))
  (type $fn2 (func (param i32 i32) (result i32)))
