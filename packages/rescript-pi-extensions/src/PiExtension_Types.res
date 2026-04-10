// Task 2.2: Opaque identifier types and supporting types
// Task 2.3: Opaque types for pi-internal imports

// ============================================================================
// Opaque Identifier Types
// ============================================================================

module ToolCallId: {
  type t
  external fromString: string => t = "%identity"
  external toString: t => string = "%identity"
} = {
  type t = string
  external fromString: string => t = "%identity"
  external toString: t => string = "%identity"
}

module EntryId: {
  type t
  external fromString: string => t = "%identity"
  external toString: t => string = "%identity"
} = {
  type t = string
  external fromString: string => t = "%identity"
  external toString: t => string = "%identity"
}

module KeyId: {
  type t
  external fromString: string => t = "%identity"
  external toString: t => string = "%identity"
} = {
  type t = string
  external fromString: string => t = "%identity"
  external toString: t => string = "%identity"
}

// ============================================================================
// Opaque Types for pi-internal imports (Task 2.3)
// ============================================================================

// These are abstract types used in event/context bindings but not constructed
// by extension authors. They reference pi-internal modules.

type agentMessage
type model
type sessionManager
type modelRegistry
type compactionPreparation
type compactionResult
type bashOperations
type bashResult
type tui
type theme
type editorTheme
type keybindingsManager
type eventBus
type footerDataProvider
type overlayHandle
type overlayOptions
type abortSignal
type imageContent
type textContent
type textOrImageContent
type assistantMessageEvent
type toolResultMessage
type sessionEntry
type compactionEntry
type branchSummaryEntry
type editorComponent

// ============================================================================
// Supporting Types
// ============================================================================

type contextUsage = {
  tokens: Nullable.t<int>,
  contextWindow: int,
  percent: Nullable.t<float>,
}

type compactOptions = {
  customInstructions?: string,
  onComplete?: compactionResult => unit,
  onError?: JsExn.t => unit,
}

type execOptions = {
  signal?: abortSignal,
  timeout?: int,
  cwd?: string,
}

type execResult = {
  stdout: string,
  stderr: string,
  code: int,
  killed: bool,
}

type sourceInfo

type slashCommandInfo = {
  name: string,
  description?: string,
  source: string,
  sourceInfo: sourceInfo,
}

type autocompleteItem = {
  value: string,
  label: string,
  description?: string,
}

@tag("action")
type inputEventResult =
  | @as("continue") Continue
  | @as("transform") Transform({text: string, images?: array<imageContent>})
  | @as("handled") Handled

type widgetPlacement = [#aboveEditor | #belowEditor]

type widgetOptions = {
  placement?: widgetPlacement,
}

type messageRenderOptions = {
  expanded: bool,
}

type customMessage = {
  role: string,
  customType: string,
  content: JSON.t, // string | (TextContent | ImageContent)[] at runtime
  display: bool,
  details?: JSON.t,
  timestamp: float,
}

type customMessagePick = {
  customType: string,
  content?: JSON.t, // string | (TextContent | ImageContent)[] at runtime
  display?: bool,
  details?: JSON.t,
}

type sendMessageOptions = {
  triggerTurn?: bool,
  deliverAs?: [#steer | #followUp | #nextTurn],
}

type sendUserMessageOptions = {
  deliverAs?: [#steer | #followUp],
}

type terminalInputResult = {
  consume?: bool,
  data?: string,
}

type terminalInputHandler = string => option<terminalInputResult>

type extensionUIDialogOptions = {
  signal?: abortSignal,
  timeout?: int,
}

type themeInfo = {
  name: string,
  path: option<string>,
}

type setThemeResult = {
  success: bool,
  error?: string,
}

type modelSelectSource = [#set | #cycle | #restore]

type inputSource = [#interactive | #rpc | #extension]

type thinkingLevel = [#none | #concise | #verbose]

type flagOptions = {
  description?: string,
  @as("type") type_: [#boolean | #string],
  default?: JSON.t,
}

type newSessionOptions = {
  parentSession?: string,
  setup?: sessionManager => promise<unit>,
}

type cancelledResult = {
  cancelled: bool,
}

type navigateTreeOptions = {
  summarize?: bool,
  customInstructions?: string,
  replaceInstructions?: bool,
  label?: string,
}

// Tree navigation preparation data
type treePreparation = {
  targetId: string,
  oldLeafId: Nullable.t<string>,
  commonAncestorId: Nullable.t<string>,
  entriesToSummarize: array<sessionEntry>,
  userWantsSummary: bool,
  customInstructions?: string,
  replaceInstructions?: bool,
  label?: string,
}
