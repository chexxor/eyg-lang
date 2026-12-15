(module
  (import "host" "mkvalue" (func $mk (result externref)))
  (func (export "main") (result externref) (call $mk))
)
