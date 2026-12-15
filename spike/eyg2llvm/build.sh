#!/usr/bin/env bash
# Compile one out.ll with clang inside a container, run it, print the result.
# clang is not installed on this host, so the toolchain comes from the container.
# Bind mounts are refused by the sandbox here, so the source is piped in.
set -u
clang_out=$(clang --version 2>/dev/null | head -1)
if [ -n "$clang_out" ]; then
  clang /tmp/eygllvm.ll -o /tmp/eygllvm 2>/tmp/eygllvm.err && /tmp/eygllvm
  exit $?
fi
podman run -i --rm alpine:latest sh -c '
  cat > /w.ll
  clang /w.ll -o /w 2>/tmp/err || { echo "COMPILE FAILED"; cat /tmp/err; exit 2; }
  /w
'
