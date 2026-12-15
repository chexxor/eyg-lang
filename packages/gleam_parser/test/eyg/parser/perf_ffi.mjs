// Wall clock for the JS target: microseconds since load. The leading zeros
// make perf_clock.now_micros/0 behave identically on both backends - only
// differences between readings are meaningful.

export function now_parts() {
  return [0, 0, Math.round(performance.now() * 1000)];
}