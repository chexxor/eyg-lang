import gleam/string
import loam/system
import simplifile

/// The platform pair in the report's own terms: what to say, and what to do.
/// The hint is chosen per cause - a file that exists but is not valid UTF-8 is
/// not told to check the path - and the text rendering is the shape the report
/// channel carries, so the machine form can decode it back into fields.
pub fn missing_file_names_the_path_and_says_how_to_find_it_test() {
  let #(description, hint) = system.file_error("/gone.eyg", simplifile.Enoent)
  assert description == "no such file: /gone.eyg"
  assert string.contains(hint, "check the path")
  assert string.contains(hint, "file exists")
}

pub fn a_file_that_is_not_utf8_is_not_told_to_check_the_path_test() {
  // The measured gap: the file exists and is readable, and the hint used to
  // say so was wrong - "check the path is correct and readable".
  let #(description, hint) = system.file_error("/bad.eyg", simplifile.NotUtf8)
  assert description == "could not read /bad.eyg: File not UTF-8 encoded"
  assert string.contains(hint, "not valid UTF-8")
  assert !string.contains(hint, "check the path")
}

pub fn a_path_through_a_file_names_its_own_cause_test() {
  let #(description, hint) =
    system.file_error("/file/child", simplifile.Enotdir)
  assert string.contains(description, "Not a directory")
  assert string.contains(hint, "not a directory")
}

pub fn the_text_rendering_is_the_shape_the_channel_carries_test() {
  // `error:` row, then `hint:` row - the CLI decodes this shape back into the
  // container's message and hint fields in the machine form.
  let #(description, hint) = system.file_error("/bad.eyg", simplifile.NotUtf8)
  assert system.format_file_error("/bad.eyg", simplifile.NotUtf8)
    == "error: " <> description <> "\nhint: " <> hint
}
