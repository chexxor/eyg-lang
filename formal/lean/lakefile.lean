import Lake
open Lake DSL

package lean where
  leanOptions := #[
    ⟨`pp.unicode.fun, true⟩
  ]

@[default_target]
lean_lib Theorems where
  globs := #[Glob.one `Theorems]
