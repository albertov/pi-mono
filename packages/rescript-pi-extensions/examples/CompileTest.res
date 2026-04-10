// Task 10.2: Compile-time verification of type signatures
// NOT a runtime test — verifies bindings compile correctly.

// Event subscription — at least one from each category
let testEventSubscriptions = (pi: PiExtension.extensionApi) => {
  // Resource
  pi->PiExtension.On.Resource.onDiscover((event, _ctx) => {
    let _ = event.cwd
    let _ = event.reason
    Promise.resolve(Nullable.null)
  })

  // Session
  pi->PiExtension.On.Session.onStart((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Session.onBeforeSwitch((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Session.onShutdown((_event, _ctx) => Promise.resolve())

  // Agent
  pi->PiExtension.On.Agent.onStart((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Agent.onEnd((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Agent.onContext((_event, _ctx) => Promise.resolve(Nullable.null))

  // Turn
  pi->PiExtension.On.Turn.onStart((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Turn.onEnd((_event, _ctx) => Promise.resolve())

  // Message
  pi->PiExtension.On.Message.onStart((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Message.onUpdate((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.Message.onEnd((_event, _ctx) => Promise.resolve())

  // ToolExecution
  pi->PiExtension.On.ToolExecution.onStart((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.ToolExecution.onUpdate((_event, _ctx) => Promise.resolve())
  pi->PiExtension.On.ToolExecution.onEnd((_event, _ctx) => Promise.resolve())

  // Tool
  pi->PiExtension.On.Tool.onCall((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Tool.onResult((_event, _ctx) => Promise.resolve(Nullable.null))

  // Model
  pi->PiExtension.On.Model.onSelect((_event, _ctx) => Promise.resolve())

  // Input
  pi->PiExtension.On.Input.onUserBash((_event, _ctx) => Promise.resolve(Nullable.null))
  pi->PiExtension.On.Input.onInput((_event, _ctx) => Promise.resolve(Nullable.null))
}

// Tool registration with TypeBox schema
type myParams = {query: string}

let testToolRegistration = (pi: PiExtension.extensionApi) => {
  pi->PiExtension.registerTool({
    name: "my_tool",
    label: "My Tool",
    description: "A test tool",
    parameters: TypeBox.object(
      Dict.fromArray([("query", TypeBox.string())]),
    ),
    execute: (_toolCallId, _params: myParams, _signal, _onUpdate, _ctx) => {
      Promise.resolve(
        PiExtension_Tool.makeResult(~content=[], ~isError=false, ()),
      )
    },
  })
}

// Command registration
let testCommandRegistration = (pi: PiExtension.extensionApi) => {
  pi->PiExtension.registerCommand(
    "test-cmd",
    {
      description: "A test command",
      handler: (_args, _ctx) => Promise.resolve(),
    },
  )
}

// UI method calls
let testUI = (ctx: PiExtension_Context.extensionContext) => {
  let ui = ctx->PiExtension_Context.ui
  ui->PiExtension_UI.notify("hello", ~type_=#info)
  let _ = ui->PiExtension_UI.confirm("Title", "Message")
  let _ = ui->PiExtension_UI.select("Pick", ["a", "b"])
  ui->PiExtension_UI.setStatus("key", Some("value"))
  ui->PiExtension_UI.setWidgetText("w", Some(["line1"]))
  let _ = ui->PiExtension_UI.theme
  let _ = ui->PiExtension_UI.getToolsExpanded
  ui->PiExtension_UI.setToolsExpanded(true)
}

// Context field access
let testContext = (ctx: PiExtension_Context.extensionContext) => {
  let _ = ctx->PiExtension_Context.cwd
  let _ = ctx->PiExtension_Context.hasUI
  let _ = ctx->PiExtension_Context.isIdle
  let _ = ctx->PiExtension_Context.signal
  let _ = ctx->PiExtension_Context.model
  let _ = ctx->PiExtension_Context.getContextUsage
  let _ = ctx->PiExtension_Context.getSystemPrompt
}

// ToolCallEvent classification
let testToolClassification = (raw: PiExtension_Tool.toolCallEventRaw) => {
  let event = PiExtension_Tool.classifyToolCall(raw)
  switch event {
  | Bash({toolCallId, input}) => {
      let _ = toolCallId
      let _ = input.command
    }
  | Read({input, _}) => {
      let _ = input.path
    }
  | Edit({input, _}) => {
      let _ = input.path
      let _ = input.edits // array<{oldText: string, newText: string}>
    }
  | Write({input, _}) => {
      let _ = input.path
      let _ = input.content
    }
  | Grep({input, _}) => {
      let _ = input.pattern
    }
  | Find({input, _}) => {
      let _ = input.pattern
    }
  | Ls({input, _}) => {
      let _ = input
    }
  | Custom({toolName, toolCallId, input}) => {
      let _ = toolName
      let _ = toolCallId
      let _ = input
    }
  }
}

// InputEventResult tagged variant
let testInputEventResult = (): PiExtension_Types.inputEventResult => {
  Transform({text: "modified"})
}
