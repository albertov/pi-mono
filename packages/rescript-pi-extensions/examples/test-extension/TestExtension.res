// Integration test extension: registers a tool with TypeBox schema
// and subscribes to agent_start/agent_end events.
// Loaded by vitest via jiti to verify the full ReScript → JS → pi pipeline.

type queryParams = {query: string}

let default = (pi: PiExtension.extensionApi) => {
  // Register a tool with a TypeBox schema
  pi->PiExtension.registerTool({
    name: "rescript_search",
    label: "ReScript Search",
    description: "A search tool defined in ReScript",
    parameters: TypeBox.object(
      Dict.fromArray([
        ("query", TypeBox.string()),
        ("limit", TypeBox.optional(TypeBox.integer())),
      ]),
    ),
    execute: (_toolCallId, _params: queryParams, _signal, _onUpdate, _ctx) => {
      Promise.resolve(
        PiExtension_Tool.makeResult(
          ~content=[],
          ~isError=false,
          (),
        ),
      )
    },
  })

  // Register a command
  pi->PiExtension.registerCommand(
    "rescript-hello",
    {
      description: "A command defined in ReScript",
      handler: (_args, _ctx) => Promise.resolve(),
    },
  )

  // Subscribe to events
  pi->PiExtension.On.Agent.onStart((_event, _ctx) => {
    Promise.resolve()
  })

  pi->PiExtension.On.Agent.onEnd((_event, _ctx) => {
    Promise.resolve()
  })
}
