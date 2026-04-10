// Task 2.1: TUI Component types
// Pi's TUI is a custom immediate-mode renderer. Components return string[] lines.

type component = {
  render: int => array<string>,
  invalidate: unit => unit,
  handleInput?: string => unit,
  wantsKeyRelease?: bool,
}

type componentWithDispose = {
  render: int => array<string>,
  invalidate: unit => unit,
  handleInput?: string => unit,
  wantsKeyRelease?: bool,
  dispose?: unit => unit,
}
