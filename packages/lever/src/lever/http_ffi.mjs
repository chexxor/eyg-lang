// lever HTTP FFI: fetch a URL as text. Non-2xx responses reject, so the
// Gleam side turns the promise into Result(String, String).
export function fetch_text(url) {
  return fetch(url).then((response) => {
    if (!response.ok) {
      throw new Error("HTTP " + response.status + " for " + url);
    }
    return response.text();
  });
}