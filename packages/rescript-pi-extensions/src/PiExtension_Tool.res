// Tasks 5.1–5.5: Tool types, events, classifier, and definitions

open PiExtension_Types
open PiExtension_Component
open PiExtension_Context

// ============================================================================
// Per-tool input types (Task 5.1)
// ============================================================================

type bashToolInput = {
  command: string,
  timeout?: int,
}

type readToolInput = {
  path: string,
  offset?: int,
  limit?: int,
}

type replaceEdit = {
  oldText: string,
  newText: string,
}

type editToolInput = {
  path: string,
  edits: array<replaceEdit>,
}

type writeToolInput = {
  path: string,
  content: string,
}

type grepToolInput = {
  pattern: string,
  path?: string,
  glob?: string,
  ignoreCase?: bool,
  literal?: bool,
  context?: int,
  limit?: int,
}

type findToolInput = {
  pattern: string,
  path?: string,
  limit?: int,
}

type lsToolInput = {
  path?: string,
  limit?: int,
}

// ============================================================================
// Per-tool detail types for ToolResultEvent (Task 5.1)
// ============================================================================

type truncationResult = {
  truncated: bool,
  originalSize: int,
  truncatedSize: int,
}

type bashToolDetails = {
  truncation?: truncationResult,
  fullOutputPath?: string,
}

type readToolDetails = {
  truncation?: truncationResult,
}

type editToolDetails = {
  diff: string,
  firstChangedLine?: int,
}

type grepToolDetails = {
  truncation?: truncationResult,
  matchLimitReached?: int,
  linesTruncated?: bool,
}

type findToolDetails = {
  truncation?: truncationResult,
  resultLimitReached?: int,
}

type lsToolDetails = {
  truncation?: truncationResult,
  entryLimitReached?: int,
}

// ============================================================================
// ToolCallEvent classifier (Task 5.2)
// ============================================================================

type toolCallEventRaw

@get external getToolName: toolCallEventRaw => string = "toolName"
@get external getToolCallId: toolCallEventRaw => string = "toolCallId"
@get external getRawInput: toolCallEventRaw => Dict.t<JSON.t> = "input"
// Typed input accessors for built-in tools
@get external getBashInput: toolCallEventRaw => bashToolInput = "input"
@get external getReadInput: toolCallEventRaw => readToolInput = "input"
@get external getEditInput: toolCallEventRaw => editToolInput = "input"
@get external getWriteInput: toolCallEventRaw => writeToolInput = "input"
@get external getGrepInput: toolCallEventRaw => grepToolInput = "input"
@get external getFindInput: toolCallEventRaw => findToolInput = "input"
@get external getLsInput: toolCallEventRaw => lsToolInput = "input"

type toolCallEvent =
  | Bash({toolCallId: string, input: bashToolInput})
  | Read({toolCallId: string, input: readToolInput})
  | Edit({toolCallId: string, input: editToolInput})
  | Write({toolCallId: string, input: writeToolInput})
  | Grep({toolCallId: string, input: grepToolInput})
  | Find({toolCallId: string, input: findToolInput})
  | Ls({toolCallId: string, input: lsToolInput})
  | Custom({toolName: string, toolCallId: string, input: Dict.t<JSON.t>})

let classifyToolCall: toolCallEventRaw => toolCallEvent = raw => {
  let toolName = raw->getToolName
  let toolCallId = raw->getToolCallId
  switch toolName {
  | "bash" => Bash({toolCallId, input: raw->getBashInput})
  | "read" => Read({toolCallId, input: raw->getReadInput})
  | "edit" => Edit({toolCallId, input: raw->getEditInput})
  | "write" => Write({toolCallId, input: raw->getWriteInput})
  | "grep" => Grep({toolCallId, input: raw->getGrepInput})
  | "find" => Find({toolCallId, input: raw->getFindInput})
  | "ls" => Ls({toolCallId, input: raw->getLsInput})
  | _ => Custom({toolName, toolCallId, input: raw->getRawInput})
  }
}

// ============================================================================
// ToolResultEvent classifier (Task 5.2)
// ============================================================================

type toolResultEventRaw

@get external getResultToolName: toolResultEventRaw => string = "toolName"
@get external getResultToolCallId: toolResultEventRaw => string = "toolCallId"
@get external getResultInput: toolResultEventRaw => Dict.t<JSON.t> = "input"
@get external getResultContent: toolResultEventRaw => array<textOrImageContent> = "content"
@get external getResultIsError: toolResultEventRaw => bool = "isError"
@get external getRawDetails: toolResultEventRaw => JSON.t = "details"
// Typed details accessors for built-in tools
@get external getBashDetails: toolResultEventRaw => option<bashToolDetails> = "details"
@get external getReadDetails: toolResultEventRaw => option<readToolDetails> = "details"
@get external getEditDetails: toolResultEventRaw => option<editToolDetails> = "details"
@get external getGrepDetails: toolResultEventRaw => option<grepToolDetails> = "details"
@get external getFindDetails: toolResultEventRaw => option<findToolDetails> = "details"
@get external getLsDetails: toolResultEventRaw => option<lsToolDetails> = "details"

type toolResultEvent =
  | BashResult({toolCallId: string, input: Dict.t<JSON.t>, content: array<textOrImageContent>, isError: bool, details: option<bashToolDetails>})
  | ReadResult({toolCallId: string, input: Dict.t<JSON.t>, content: array<textOrImageContent>, isError: bool, details: option<readToolDetails>})
  | EditResult({toolCallId: string, input: Dict.t<JSON.t>, content: array<textOrImageContent>, isError: bool, details: option<editToolDetails>})
  | WriteResult({toolCallId: string, input: Dict.t<JSON.t>, content: array<textOrImageContent>, isError: bool, details: option<JSON.t>})
  | GrepResult({toolCallId: string, input: Dict.t<JSON.t>, content: array<textOrImageContent>, isError: bool, details: option<grepToolDetails>})
  | FindResult({toolCallId: string, input: Dict.t<JSON.t>, content: array<textOrImageContent>, isError: bool, details: option<findToolDetails>})
  | LsResult({toolCallId: string, input: Dict.t<JSON.t>, content: array<textOrImageContent>, isError: bool, details: option<lsToolDetails>})
  | CustomResult({toolName: string, toolCallId: string, input: Dict.t<JSON.t>, content: array<textOrImageContent>, isError: bool, details: JSON.t})

let classifyToolResult: toolResultEventRaw => toolResultEvent = raw => {
  let toolName = raw->getResultToolName
  let toolCallId = raw->getResultToolCallId
  let input = raw->getResultInput
  let content = raw->getResultContent
  let isError = raw->getResultIsError
  switch toolName {
  | "bash" => BashResult({toolCallId, input, content, isError, details: raw->getBashDetails})
  | "read" => ReadResult({toolCallId, input, content, isError, details: raw->getReadDetails})
  | "edit" => EditResult({toolCallId, input, content, isError, details: raw->getEditDetails})
  | "write" => WriteResult({toolCallId, input, content, isError, details: None})
  | "grep" => GrepResult({toolCallId, input, content, isError, details: raw->getGrepDetails})
  | "find" => FindResult({toolCallId, input, content, isError, details: raw->getFindDetails})
  | "ls" => LsResult({toolCallId, input, content, isError, details: raw->getLsDetails})
  | _ => CustomResult({toolName, toolCallId, input, content, isError, details: raw->getRawDetails})
  }
}

// ============================================================================
// ToolRenderContext and related (Task 5.3)
// ============================================================================

type toolRenderContext = {
  args: JSON.t,
  toolCallId: string,
  invalidate: unit => unit,
  lastComponent: option<component>,
  state: JSON.t,
  cwd: string,
  executionStarted: bool,
  argsComplete: bool,
  isPartial: bool,
  expanded: bool,
  showImages: bool,
  isError: bool,
}

type toolRenderResultOptions = {
  expanded: bool,
  isPartial: bool,
}

type toolUpdateCallback = JSON.t => unit

// Tool result — opaque type with constructor and accessors
type toolResult

@obj external makeResult: (
  ~content: array<textOrImageContent>,
  ~isError: bool,
  ~details: JSON.t=?,
  unit,
) => toolResult = ""

@get external getContent: toolResult => array<textOrImageContent> = "content"
@get external getIsError: toolResult => bool = "isError"
@get external getDetails: toolResult => option<JSON.t> = "details"

// ============================================================================
// ToolDefinition (Task 5.4)
// ============================================================================

type toolDefinition<'params> = {
  name: string,
  label: string,
  description: string,
  promptSnippet?: string,
  promptGuidelines?: array<string>,
  parameters: TypeBox.schema,
  prepareArguments?: JSON.t => 'params,
  execute: (string, 'params, option<abortSignal>, option<toolUpdateCallback>, extensionContext) => promise<toolResult>,
  renderCall?: ('params, theme, toolRenderContext) => component,
  renderResult?: (toolResult, toolRenderResultOptions, theme, toolRenderContext) => component,
}

// ============================================================================
// ToolInfo (Task 5.5)
// ============================================================================

type toolInfo = {
  name: string,
  description: string,
  parameters: TypeBox.schema,
  sourceInfo: sourceInfo,
}
