// A host with no EYG knowledge: no certificate export, nothing to edit.
// Its declaration lives beside it, in host.eygffi.json.
export function slug(text) {
  return text.toLowerCase().trim().replace(/[^a-z0-9]+/g, "-");
}
