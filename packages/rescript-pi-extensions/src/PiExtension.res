// Tasks 8.1–8.4: Main module — ExtensionAPI, event subscription, registration, actions

open PiExtension_Types
open PiExtension_Events
open PiExtension_Component
open PiExtension_Tool
open PiExtension_Context

// ============================================================================
// ExtensionAPI abstract type
// ============================================================================

type extensionApi

// ============================================================================
// Event Subscription — On module (Task 8.1)
// ============================================================================

module On = {
  module Resource = {
    @send
    external onDiscover: (
      extensionApi,
      @as("resources_discover") _,
      resultHandler<resourcesDiscoverEvent, resourcesDiscoverResult>,
    ) => unit = "on"
  }

  module Session = {
    @send
    external onStart: (
      extensionApi,
      @as("session_start") _,
      voidHandler<sessionStartEvent>,
    ) => unit = "on"

    @send
    external onBeforeSwitch: (
      extensionApi,
      @as("session_before_switch") _,
      resultHandler<sessionBeforeSwitchEvent, sessionBeforeSwitchResult>,
    ) => unit = "on"

    @send
    external onBeforeFork: (
      extensionApi,
      @as("session_before_fork") _,
      resultHandler<sessionBeforeForkEvent, sessionBeforeForkResult>,
    ) => unit = "on"

    @send
    external onBeforeCompact: (
      extensionApi,
      @as("session_before_compact") _,
      resultHandler<sessionBeforeCompactEvent, sessionBeforeCompactResult>,
    ) => unit = "on"

    @send
    external onCompact: (
      extensionApi,
      @as("session_compact") _,
      voidHandler<sessionCompactEvent>,
    ) => unit = "on"

    @send
    external onShutdown: (
      extensionApi,
      @as("session_shutdown") _,
      voidHandler<sessionShutdownEvent>,
    ) => unit = "on"

    @send
    external onBeforeTree: (
      extensionApi,
      @as("session_before_tree") _,
      resultHandler<sessionBeforeTreeEvent, sessionBeforeTreeResult>,
    ) => unit = "on"

    @send
    external onTree: (
      extensionApi,
      @as("session_tree") _,
      voidHandler<sessionTreeEvent>,
    ) => unit = "on"
  }

  module Agent = {
    @send
    external onContext: (
      extensionApi,
      @as("context") _,
      resultHandler<contextEvent, contextEventResult>,
    ) => unit = "on"

    @send
    external onBeforeProviderRequest: (
      extensionApi,
      @as("before_provider_request") _,
      resultHandler<beforeProviderRequestEvent, beforeProviderRequestEventResult>,
    ) => unit = "on"

    @send
    external onBeforeStart: (
      extensionApi,
      @as("before_agent_start") _,
      resultHandler<beforeAgentStartEvent, beforeAgentStartEventResult>,
    ) => unit = "on"

    @send
    external onStart: (
      extensionApi,
      @as("agent_start") _,
      voidHandler<agentStartEvent>,
    ) => unit = "on"

    @send
    external onEnd: (
      extensionApi,
      @as("agent_end") _,
      voidHandler<agentEndEvent>,
    ) => unit = "on"
  }

  module Turn = {
    @send
    external onStart: (
      extensionApi,
      @as("turn_start") _,
      voidHandler<turnStartEvent>,
    ) => unit = "on"

    @send
    external onEnd: (
      extensionApi,
      @as("turn_end") _,
      voidHandler<turnEndEvent>,
    ) => unit = "on"
  }

  module Message = {
    @send
    external onStart: (
      extensionApi,
      @as("message_start") _,
      voidHandler<messageStartEvent>,
    ) => unit = "on"

    @send
    external onUpdate: (
      extensionApi,
      @as("message_update") _,
      voidHandler<messageUpdateEvent>,
    ) => unit = "on"

    @send
    external onEnd: (
      extensionApi,
      @as("message_end") _,
      voidHandler<messageEndEvent>,
    ) => unit = "on"
  }

  module ToolExecution = {
    @send
    external onStart: (
      extensionApi,
      @as("tool_execution_start") _,
      voidHandler<toolExecutionStartEvent>,
    ) => unit = "on"

    @send
    external onUpdate: (
      extensionApi,
      @as("tool_execution_update") _,
      voidHandler<toolExecutionUpdateEvent>,
    ) => unit = "on"

    @send
    external onEnd: (
      extensionApi,
      @as("tool_execution_end") _,
      voidHandler<toolExecutionEndEvent>,
    ) => unit = "on"
  }

  module Tool = {
    @send
    external onCall: (
      extensionApi,
      @as("tool_call") _,
      resultHandler<toolCallEventRaw, toolCallEventResult>,
    ) => unit = "on"

    @send
    external onResult: (
      extensionApi,
      @as("tool_result") _,
      resultHandler<toolResultEventRaw, toolResultEventResult>,
    ) => unit = "on"
  }

  module Model = {
    @send
    external onSelect: (
      extensionApi,
      @as("model_select") _,
      voidHandler<modelSelectEvent>,
    ) => unit = "on"
  }

  module Input = {
    @send
    external onUserBash: (
      extensionApi,
      @as("user_bash") _,
      resultHandler<userBashEvent, userBashEventResult>,
    ) => unit = "on"

    @send
    external onInput: (
      extensionApi,
      @as("input") _,
      resultHandler<inputEvent, inputEventResult>,
    ) => unit = "on"
  }
}

// ============================================================================
// Registration Methods (Task 8.2)
// ============================================================================

type commandOptions = {
  description?: string,
  getArgumentCompletions?: string => Nullable.t<array<autocompleteItem>>,
  handler: (string, extensionCommandContext) => promise<unit>,
}

type shortcutOptions = {
  description?: string,
  handler: extensionContext => promise<unit>,
}

@send external registerTool: (extensionApi, toolDefinition<'params>) => unit = "registerTool"
@send external registerCommand: (extensionApi, string, commandOptions) => unit = "registerCommand"
@send external registerShortcut: (extensionApi, KeyId.t, shortcutOptions) => unit = "registerShortcut"
@send external registerFlag: (extensionApi, string, flagOptions) => unit = "registerFlag"
@send external getFlag: (extensionApi, string) => option<JSON.t> = "getFlag"

type messageRenderer = (customMessage, messageRenderOptions, theme) => option<component>

@send external registerMessageRenderer: (extensionApi, string, messageRenderer) => unit = "registerMessageRenderer"
@send external registerProvider: (extensionApi, string, PiExtension_Provider.providerConfig) => unit = "registerProvider"
@send external unregisterProvider: (extensionApi, string) => unit = "unregisterProvider"

// ============================================================================
// Action Methods (Task 8.3)
// ============================================================================

@send external sendMessage: (extensionApi, customMessagePick, ~options: sendMessageOptions=?) => unit = "sendMessage"
@send external sendUserMessage: (extensionApi, string, ~options: sendUserMessageOptions=?) => unit = "sendUserMessage"
@send external sendUserMessageContent: (extensionApi, array<textOrImageContent>, ~options: sendUserMessageOptions=?) => unit = "sendUserMessage"
@send external appendEntry: (extensionApi, string, ~data: JSON.t=?) => unit = "appendEntry"

@send external setSessionName: (extensionApi, string) => unit = "setSessionName"
@send external getSessionName: extensionApi => option<string> = "getSessionName"
@send external setLabel: (extensionApi, string, option<string>) => unit = "setLabel"

@send external exec: (extensionApi, string, array<string>, ~options: execOptions=?) => promise<execResult> = "exec"

@send external getActiveTools: extensionApi => array<string> = "getActiveTools"
@send external getAllTools: extensionApi => array<toolInfo> = "getAllTools"
@send external setActiveTools: (extensionApi, array<string>) => unit = "setActiveTools"
@send external getCommands: extensionApi => array<slashCommandInfo> = "getCommands"

@send external setModel: (extensionApi, model) => promise<bool> = "setModel"
@send external getThinkingLevel: extensionApi => thinkingLevel = "getThinkingLevel"
@send external setThinkingLevel: (extensionApi, thinkingLevel) => unit = "setThinkingLevel"

// EventBus accessor
@get external events: extensionApi => eventBus = "events"

// ============================================================================
// Extension Factory Type (Task 8.4)
// ============================================================================

type extensionFactory = extensionApi => unit
type extensionFactoryAsync = extensionApi => promise<unit>
