(module
  (memory (export "mem") 1)
  (global $arena (mut i32) (i32.const 64))
  (func $f(param i32) (param i32) (result i32) (local i32 )
    local.get 0
    local.get 1
    i32.add
    local.set 2
    local.get 2
  )
  (func (export "main") (result i32)
    i32.const 2
    i32.const 3
    call $f
  )
)
