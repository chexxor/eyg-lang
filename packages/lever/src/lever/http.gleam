import gleam/javascript/promise

/// Fetch a URL as text. Rejected promises are the FFI's way of reporting a
/// non-2xx response or a network failure; callers turn them into
/// `Result` with `promise.rescue`.
@external(javascript, "./http_ffi.mjs", "fetch_text")
pub fn fetch_text(url: String) -> promise.Promise(String)
