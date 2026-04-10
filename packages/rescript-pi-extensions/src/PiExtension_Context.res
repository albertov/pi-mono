// Tasks 6.1–6.2: ExtensionContext and ExtensionCommandContext bindings

open PiExtension_Types

// ============================================================================
// ExtensionContext (Task 6.1)
// ============================================================================

type extensionContext

// Field accessors
@get external ui: extensionContext => PiExtension_UI.extensionUIContext = "ui"
@get external hasUI: extensionContext => bool = "hasUI"
@get external cwd: extensionContext => string = "cwd"
@get external sessionManager: extensionContext => sessionManager = "sessionManager"
@get external modelRegistry: extensionContext => modelRegistry = "modelRegistry"
@get external model: extensionContext => option<model> = "model"
@get external signal: extensionContext => option<abortSignal> = "signal"

// Method bindings
@send external isIdle: extensionContext => bool = "isIdle"
@send external abort: extensionContext => unit = "abort"
@send external hasPendingMessages: extensionContext => bool = "hasPendingMessages"
@send external shutdown: extensionContext => unit = "shutdown"
@send external getContextUsage: extensionContext => option<contextUsage> = "getContextUsage"
@send external compact: (extensionContext, ~options: compactOptions=?) => unit = "compact"
@send external getSystemPrompt: extensionContext => string = "getSystemPrompt"

// ============================================================================
// ExtensionCommandContext (Task 6.2)
// ============================================================================

type extensionCommandContext

// Identity cast for accessing base context fields
external toContext: extensionCommandContext => extensionContext = "%identity"

// Command-only field accessors (delegate to toContext for base fields)
@get external commandUi: extensionCommandContext => PiExtension_UI.extensionUIContext = "ui"
@get external commandHasUI: extensionCommandContext => bool = "hasUI"
@get external commandCwd: extensionCommandContext => string = "cwd"

// Command-only methods
@send external waitForIdle: extensionCommandContext => promise<unit> = "waitForIdle"
@send external newSession: (extensionCommandContext, ~options: newSessionOptions=?) => promise<cancelledResult> = "newSession"
@send external fork: (extensionCommandContext, string) => promise<cancelledResult> = "fork"
@send external navigateTree: (extensionCommandContext, string, ~options: navigateTreeOptions=?) => promise<cancelledResult> = "navigateTree"
@send external switchSession: (extensionCommandContext, string) => promise<cancelledResult> = "switchSession"
@send external reload: extensionCommandContext => promise<unit> = "reload"
