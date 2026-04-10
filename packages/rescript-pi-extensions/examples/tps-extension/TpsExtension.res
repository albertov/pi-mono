// Task 9.1: Port of .pi/extensions/tps.ts to ReScript

let default = (pi: PiExtension.extensionApi) => {
  let agentStartMs = ref(None)

  pi->PiExtension.On.Agent.onStart((_event, _ctx) => {
    agentStartMs := Some(Date.now())
    Promise.resolve()
  })

  pi->PiExtension.On.Agent.onEnd((event, ctx) => {
    if !(ctx->PiExtension_Context.hasUI) {
      Promise.resolve()
    } else {
      switch agentStartMs.contents {
      | None => Promise.resolve()
      | Some(startMs) => {
          agentStartMs := None
          let elapsedMs = Date.now() -. startMs
          if elapsedMs <= 0.0 {
            Promise.resolve()
          } else {
            // Access messages from the event — opaque agentMessage type
            // We need to use raw JS to access usage since agentMessage is opaque
            let messages = event.messages
            let output = ref(0)
            let input = ref(0)
            let cacheRead = ref(0)
            let cacheWrite = ref(0)
            let totalTokens = ref(0)

            messages->Array.forEach(msg => {
              // agentMessage is opaque, use Obj.magic to access usage fields
              let msg: {..} = msg->Obj.magic
              let role: string = msg["role"]
              if role === "assistant" {
                let usage: {..} = msg["usage"]
                input := input.contents + (usage["input"]->Obj.magic: int)
                output := output.contents + (usage["output"]->Obj.magic: int)
                cacheRead := cacheRead.contents + (usage["cacheRead"]->Obj.magic: int)
                cacheWrite := cacheWrite.contents + (usage["cacheWrite"]->Obj.magic: int)
                totalTokens := totalTokens.contents + (usage["totalTokens"]->Obj.magic: int)
              }
            })

            if output.contents <= 0 {
              Promise.resolve()
            } else {
              let elapsedSeconds = elapsedMs /. 1000.0
              let tokensPerSecond = Int.toFloat(output.contents) /. elapsedSeconds
              let ui = ctx->PiExtension_Context.ui
              let message =
                `TPS ${Float.toFixed(tokensPerSecond, ~digits=1)} tok/s. out ${Int.toString(output.contents)}, in ${Int.toString(input.contents)}, cache r/w ${Int.toString(cacheRead.contents)}/${Int.toString(cacheWrite.contents)}, total ${Int.toString(totalTokens.contents)}, ${Float.toFixed(elapsedSeconds, ~digits=1)}s`
              ui->PiExtension_UI.notify(message, ~type_=#info)
              Promise.resolve()
            }
          }
        }
      }
    }
  })
}
