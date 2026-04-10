// Task 7.1: Provider types

// Opaque types for OAuth
type oauthCredentials
type oauthLoginCallbacks

// API type as polymorphic variant
type api = [
  | #"anthropic-messages"
  | #"openai-responses"
  | #"openai-chat"
  | #"google-gemini"
  | #"amazon-bedrock"
]

type modelCost = {
  input: float,
  output: float,
  cacheRead: float,
  cacheWrite: float,
}

type modelInput = [#text | #image]

type providerModelConfig = {
  id: string,
  name: string,
  api?: api,
  reasoning: bool,
  input: array<modelInput>,
  cost: modelCost,
  contextWindow: int,
  maxTokens: int,
  headers?: Dict.t<string>,
  compat?: JSON.t,
}

type oauthConfig = {
  name: string,
  login: oauthLoginCallbacks => promise<oauthCredentials>,
  refreshToken: oauthCredentials => promise<oauthCredentials>,
  getApiKey: oauthCredentials => string,
  modifyModels?: (JSON.t, oauthCredentials) => JSON.t,
}

type providerConfig = {
  baseUrl?: string,
  apiKey?: string,
  api?: api,
  streamSimple?: JSON.t, // opaque: (model, context, options?) => stream
  headers?: Dict.t<string>,
  authHeader?: bool,
  models?: array<providerModelConfig>,
  oauth?: oauthConfig,
}
