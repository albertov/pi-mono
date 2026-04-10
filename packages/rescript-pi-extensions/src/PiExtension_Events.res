// Tasks 4.1–4.3: Event types, result types, and handler types

open PiExtension_Types

// ============================================================================
// Handler types (Task 4.3)
// ============================================================================

type voidHandler<'event> = ('event, PiExtension_Context.extensionContext) => promise<unit>
type resultHandler<'event, 'result> = ('event, PiExtension_Context.extensionContext) => promise<Nullable.t<'result>>

// ============================================================================
// Resource Events
// ============================================================================

type resourcesDiscoverEvent = {
  @as("type") type_: string,
  cwd: string,
  reason: [#startup | #reload],
}

type resourcesDiscoverResult = {
  skillPaths?: array<string>,
  promptPaths?: array<string>,
  themePaths?: array<string>,
}

// ============================================================================
// Session Events
// ============================================================================

type sessionStartEvent = {
  @as("type") type_: string,
  reason: [#startup | #reload | #new | #resume | #fork],
  previousSessionFile?: string,
}

type sessionBeforeSwitchEvent = {
  @as("type") type_: string,
  reason: [#new | #resume],
  targetSessionFile?: string,
}

type sessionBeforeForkEvent = {
  @as("type") type_: string,
  entryId: string,
}

type sessionBeforeCompactEvent = {
  @as("type") type_: string,
  preparation: compactionPreparation,
  branchEntries: array<sessionEntry>,
  customInstructions?: string,
  signal: abortSignal,
}

type sessionCompactEvent = {
  @as("type") type_: string,
  compactionEntry: compactionEntry,
  fromExtension: bool,
}

type sessionShutdownEvent = {
  @as("type") type_: string,
}

type sessionBeforeTreeEvent = {
  @as("type") type_: string,
  preparation: treePreparation,
  signal: abortSignal,
}

type sessionTreeEvent = {
  @as("type") type_: string,
  newLeafId: Nullable.t<string>,
  oldLeafId: Nullable.t<string>,
  summaryEntry?: branchSummaryEntry,
  fromExtension?: bool,
}

// ============================================================================
// Agent Events
// ============================================================================

type contextEvent = {
  @as("type") type_: string,
  messages: array<agentMessage>,
}

type beforeProviderRequestEvent = {
  @as("type") type_: string,
  payload: JSON.t,
}

type beforeAgentStartEvent = {
  @as("type") type_: string,
  prompt: string,
  images?: array<imageContent>,
  systemPrompt: string,
}

type agentStartEvent = {
  @as("type") type_: string,
}

type agentEndEvent = {
  @as("type") type_: string,
  messages: array<agentMessage>,
}

// ============================================================================
// Turn Events
// ============================================================================

type turnStartEvent = {
  @as("type") type_: string,
  turnIndex: int,
  timestamp: float,
}

type turnEndEvent = {
  @as("type") type_: string,
  turnIndex: int,
  message: agentMessage,
  toolResults: array<toolResultMessage>,
}

// ============================================================================
// Message Events
// ============================================================================

type messageStartEvent = {
  @as("type") type_: string,
  message: agentMessage,
}

type messageUpdateEvent = {
  @as("type") type_: string,
  message: agentMessage,
  assistantMessageEvent: assistantMessageEvent,
}

type messageEndEvent = {
  @as("type") type_: string,
  message: agentMessage,
}

// ============================================================================
// Tool Execution Events
// ============================================================================

type toolExecutionStartEvent = {
  @as("type") type_: string,
  toolCallId: string,
  toolName: string,
  args: JSON.t,
}

type toolExecutionUpdateEvent = {
  @as("type") type_: string,
  toolCallId: string,
  toolName: string,
  args: JSON.t,
  partialResult: JSON.t,
}

type toolExecutionEndEvent = {
  @as("type") type_: string,
  toolCallId: string,
  toolName: string,
  result: JSON.t,
  isError: bool,
}

// ============================================================================
// Model Events
// ============================================================================

type modelSelectEvent = {
  @as("type") type_: string,
  model: model,
  previousModel: option<model>,
  source: modelSelectSource,
}

// ============================================================================
// User Events
// ============================================================================

type userBashEvent = {
  @as("type") type_: string,
  command: string,
  excludeFromContext: bool,
  cwd: string,
}

type inputEvent = {
  @as("type") type_: string,
  text: string,
  images?: array<imageContent>,
  source: inputSource,
}

// ============================================================================
// Event Result Types (Task 4.2)
// ============================================================================

type contextEventResult = {
  messages?: array<agentMessage>,
}

type beforeProviderRequestEventResult = JSON.t

type toolCallEventResult = {
  block?: bool,
  reason?: string,
}

type toolResultEventResult = {
  content?: array<textOrImageContent>,
  details?: JSON.t,
  isError?: bool,
}

type beforeAgentStartEventResult = {
  message?: customMessagePick,
  systemPrompt?: string,
}

type userBashEventResult = {
  operations?: bashOperations,
  result?: bashResult,
}

type sessionBeforeSwitchResult = {
  cancel?: bool,
}

type sessionBeforeForkResult = {
  cancel?: bool,
  skipConversationRestore?: bool,
}

type sessionBeforeCompactResult = {
  cancel?: bool,
  compaction?: compactionResult,
}

type treeSummary = {
  summary: string,
  details?: JSON.t,
}

type sessionBeforeTreeResult = {
  cancel?: bool,
  summary?: treeSummary,
  customInstructions?: string,
  replaceInstructions?: bool,
  label?: string,
}
