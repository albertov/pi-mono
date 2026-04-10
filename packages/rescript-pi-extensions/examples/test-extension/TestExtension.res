// Comprehensive integration test extension exercising the full bindings API surface.
// Loaded by vitest via jiti to verify the ReScript → JS → pi pipeline.

type queryParams = {query: string}

let default = (pi: PiExtension.extensionApi) => {
  // =========================================================================
  // Tool registration with TypeBox schema (PiExtension.registerTool, TypeBox.*)
  // =========================================================================
  pi->PiExtension.registerTool({
    name: "rescript_search",
    label: "ReScript Search",
    description: "A search tool defined in ReScript",
    promptSnippet: "Search using ReScript bindings",
    promptGuidelines: ["Use rescript_search for typed queries"],
    parameters: TypeBox.object(
      Dict.fromArray([
        ("query", TypeBox.string()),
        ("limit", TypeBox.optional(TypeBox.integer())),
        ("verbose", TypeBox.optional(TypeBox.boolean())),
      ]),
    ),
    execute: (toolCallId, _params: queryParams, _signal, _onUpdate, ctx) => {
      // Exercise context accessors
      let _ = ctx->PiExtension_Context.cwd
      let _ = ctx->PiExtension_Context.hasUI
      let _ = ctx->PiExtension_Context.isIdle
      let _ = ctx->PiExtension_Context.getSystemPrompt
      let _ = toolCallId
      Promise.resolve(
        PiExtension_Tool.makeResult(
          ~content=[],
          ~isError=false,
          (),
        ),
      )
    },
  })

  // Register a second tool with number schema to test more TypeBox constructors
  pi->PiExtension.registerTool({
    name: "rescript_count",
    label: "ReScript Count",
    description: "Counts items using ReScript",
    parameters: TypeBox.object(
      Dict.fromArray([
        ("items", TypeBox.array(TypeBox.string())),
        ("mode", TypeBox.union([TypeBox.literal("fast"), TypeBox.literal("slow")])),
        ("threshold", TypeBox.number()),
      ]),
    ),
    execute: (_toolCallId, _params, _signal, _onUpdate, _ctx) => {
      Promise.resolve(
        PiExtension_Tool.makeResult(
          ~content=[],
          ~isError=false,
          (),
        ),
      )
    },
  })

  // =========================================================================
  // Command registration (PiExtension.registerCommand)
  // =========================================================================
  pi->PiExtension.registerCommand(
    "rescript-hello",
    {
      description: "A command defined in ReScript",
      handler: (_args, ctx) => {
        // Exercise ExtensionCommandContext methods
        let baseCtx = ctx->PiExtension_Context.toContext
        let _ = baseCtx->PiExtension_Context.cwd
        Promise.resolve()
      },
    },
  )

  pi->PiExtension.registerCommand(
    "rescript-greet",
    {
      description: "Greet with completions",
      getArgumentCompletions: _prefix => {
        Nullable.make([
          {
            PiExtension_Types.value: "world",
            label: "world",
            description: "Greet the world",
          },
          {
            PiExtension_Types.value: "pi",
            label: "pi",
          },
        ])
      },
      handler: (_args, _ctx) => Promise.resolve(),
    },
  )

  // =========================================================================
  // Shortcut registration (PiExtension.registerShortcut)
  // =========================================================================
  pi->PiExtension.registerShortcut(
    PiExtension_Types.KeyId.fromString("ctrl+shift+r"),
    {
      description: "ReScript shortcut",
      handler: _ctx => Promise.resolve(),
    },
  )

  // =========================================================================
  // Flag registration (PiExtension.registerFlag, PiExtension.getFlag)
  // =========================================================================
  pi->PiExtension.registerFlag(
    "rescript-debug",
    {
      description: "Enable ReScript debug mode",
      type_: #boolean,
      default: %raw(`false`),
    },
  )

  pi->PiExtension.registerFlag(
    "rescript-output",
    {
      description: "ReScript output format",
      type_: #string,
      default: %raw(`"json"`),
    },
  )

  let _ = pi->PiExtension.getFlag("rescript-debug")

  // =========================================================================
  // Event subscriptions — all 27 events (PiExtension.On.*)
  // =========================================================================

  // Resource events
  pi->PiExtension.On.Resource.onDiscover((_event, _ctx) =>
    Promise.resolve(Nullable.null)
  )

  // Session events (8)
  pi->PiExtension.On.Session.onStart((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Session.onBeforeSwitch((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Session.onBeforeFork((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Session.onBeforeCompact((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Session.onCompact((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Session.onShutdown((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Session.onBeforeTree((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Session.onTree((_event, _ctx) => Promise.resolve())

  // Agent events (5)
  pi->PiExtension.On.Agent.onContext((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Agent.onBeforeProviderRequest((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Agent.onBeforeStart((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Agent.onStart((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Agent.onEnd((_event, _ctx) => Promise.resolve())

  // Turn events (2)
  pi->PiExtension.On.Turn.onStart((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Turn.onEnd((_event, _ctx) => Promise.resolve())

  // Message events (3)
  pi->PiExtension.On.Message.onStart((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Message.onUpdate((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Message.onEnd((_event, _ctx) => Promise.resolve())

  // Tool execution events (3)
  pi->PiExtension.On.ToolExecution.onStart((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.ToolExecution.onUpdate((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.ToolExecution.onEnd((_event, _ctx) => Promise.resolve())

  // Tool interception events (2)
  pi->PiExtension.On.Tool.onCall((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Tool.onResult((_event, _ctx) => Promise.resolve(Nullable.null))

  // Model events (1)
  pi->PiExtension.On.Model.onSelect((_event, _ctx) => Promise.resolve())

  // User events (2)
  pi->PiExtension.On.Input.onUserBash((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Input.onInput((_event, _ctx) => Promise.resolve(Nullable.null))

  // =========================================================================
  // Action methods (exercised in session_start handler, not at load time)
  // =========================================================================
  pi->PiExtension.On.Session.onStart((_event, _ctx) => {
    let _ = pi->PiExtension.getActiveTools
    let _ = pi->PiExtension.getAllTools
    let _ = pi->PiExtension.getCommands
    let _ = pi->PiExtension.getSessionName
    let _ = pi->PiExtension.getThinkingLevel
    let _ = pi->PiExtension.events
    Promise.resolve()
  })
}
