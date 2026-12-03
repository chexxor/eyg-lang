(module
)
(func $str_append2(param i32) (param i32) (result i32) (local i32 i32 i32 )
  local.get 0
  i32.const -1
  call $lookup
  local.set 2
  local.get 2
  i32.load offset=8
  local.get 1
  i32.load offset=8
  i32.add
  local.set 3
  local.get 3
  call $alloc_n
  local.set 4
  local.get 4
  local.get 2
  i32.load offset=4
  local.get 2
  i32.load offset=8
  call $copy
  local.get 4
  local.get 2
  i32.load offset=4
  local.get 2
  i32.load offset=8
  i32.add
  local.get 1
  i32.load offset=4
  local.get 1
  i32.load offset=8
  call $copy
  i32.const 2
  local.get 4
  local.get 3
  i32.const 0
  call $mk_cell
)
)
