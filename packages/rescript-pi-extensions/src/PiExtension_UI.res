// Tasks 6.3–6.4: ExtensionUIContext bindings

open PiExtension_Types
open PiExtension_Component

// ============================================================================
// ExtensionUIContext (Task 6.3)
// ============================================================================

type extensionUIContext

// Dialog methods
@send external select: (extensionUIContext, string, array<string>, ~opts: extensionUIDialogOptions=?) => promise<option<string>> = "select"
@send external confirm: (extensionUIContext, string, string, ~opts: extensionUIDialogOptions=?) => promise<bool> = "confirm"
@send external input: (extensionUIContext, string, ~placeholder: string=?, ~opts: extensionUIDialogOptions=?) => promise<option<string>> = "input"

// Notification
@send external notify: (extensionUIContext, string, ~type_: [#info | #warning | #error]=?) => unit = "notify"

// Terminal input
@send external onTerminalInput: (extensionUIContext, terminalInputHandler) => (unit => unit) = "onTerminalInput"

// Status and messages
@send external setStatus: (extensionUIContext, string, option<string>) => unit = "setStatus"
@send external setWorkingMessage: (extensionUIContext, ~message: string=?) => unit = "setWorkingMessage"
@send external setHiddenThinkingLabel: (extensionUIContext, ~label: string=?) => unit = "setHiddenThinkingLabel"

// Widget: text overload
@send external setWidgetText: (extensionUIContext, string, option<array<string>>, ~options: widgetOptions=?) => unit = "setWidget"

// Widget: component overload
@send external setWidgetComponent: (extensionUIContext, string, option<(tui, theme) => componentWithDispose>, ~options: widgetOptions=?) => unit = "setWidget"

// Footer: 3-arg factory (tui, theme, footerDataProvider)
@send external setFooter: (extensionUIContext, option<(tui, theme, footerDataProvider) => componentWithDispose>) => unit = "setFooter"

// Header: 2-arg factory (tui, theme)
@send external setHeader: (extensionUIContext, option<(tui, theme) => componentWithDispose>) => unit = "setHeader"

// Title
@send external setTitle: (extensionUIContext, string) => unit = "setTitle"

// Custom overlay: 4-arg factory (tui, theme, keybindingsManager, done)
type customOptions<'result> = {
  overlay?: bool,
  overlayOptions?: overlayOptions,
  onHandle?: overlayHandle => unit,
}
@send external custom: (extensionUIContext, (tui, theme, keybindingsManager, 'result => unit) => componentWithDispose, ~options: customOptions<'result>=?) => promise<'result> = "custom"

// Editor methods
@send external pasteToEditor: (extensionUIContext, string) => unit = "pasteToEditor"
@send external setEditorText: (extensionUIContext, string) => unit = "setEditorText"
@send external getEditorText: extensionUIContext => string = "getEditorText"
@send external editor: (extensionUIContext, string, ~prefill: string=?) => promise<option<string>> = "editor"

// Editor component: factory receives (tui, editorTheme, keybindingsManager)
@send external setEditorComponent: (extensionUIContext, option<(tui, editorTheme, keybindingsManager) => editorComponent>) => unit = "setEditorComponent"

// Theme (Task 6.4)
@get external theme: extensionUIContext => theme = "theme"
@send external getAllThemes: extensionUIContext => array<themeInfo> = "getAllThemes"
@send external getTheme: (extensionUIContext, string) => option<theme> = "getTheme"
@send external setTheme: (extensionUIContext, string) => setThemeResult = "setTheme"
@send external setThemeObj: (extensionUIContext, theme) => setThemeResult = "setTheme"

// Tools expanded (Task 6.4)
@send external getToolsExpanded: extensionUIContext => bool = "getToolsExpanded"
@send external setToolsExpanded: (extensionUIContext, bool) => unit = "setToolsExpanded"
