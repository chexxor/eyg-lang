import nodePath from "node:path";
import { createRequire } from "node:module";

const requireModule = createRequire(import.meta.url);

export function list(items) {
  return items.reduceRight((acc, element) => {
    return [element, acc]
  }, []);
}

export function object(entries) {
  return Object.fromEntries(entries)
}
// Install a host module in the registry the emitted FFI helper reads.
//
// The compiled program is evaluated inside this test process, where bare
// `require` is not in scope, so the parity check registers the same host file
// the CLI would load and hands it to the emitted code through globalThis. The
// key is the module string written into the emitted program, so both sides
// name the host the same way.
//
// The declaration a host module carries, as text.
//
// The grant comes from the host, not from the fixture: the shared suite names the
// module, and both runtimes read the same `__eygFfi` list out of it. That is what
// makes the two sides comparable - neither is told the arity by the test.
export function registerHost(path) {
  const resolved = nodePath.resolve(process.cwd(), path);
  globalThis.__eygFfiHosts ||= {};
  const module = requireModule(resolved);
  globalThis.__eygFfiHosts[path] = module;
  const certificate = module.__eygFfi ?? module.eygFfi ?? module.declarations;
  if (!Array.isArray(certificate)) return JSON.stringify({ ok: false, payload: `${path} declares no certificate` });
  return JSON.stringify({ ok: true, payload: JSON.stringify(certificate) });
}
