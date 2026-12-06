// A host module with no EYG knowledge at all: no certificate, no export naming
// convention, nothing to edit. The declaration lives beside it, in plain_host.eygffi.json.

export function slug(text) {
  return text.toLowerCase().trim().replace(/[^a-z0-9]+/g, "-");
}

export function shout(text) {
  return text.toUpperCase() + "!";
}
