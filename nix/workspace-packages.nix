# Shared list of workspace package.json files.
# Used by both node_modules.nix (FOD source filter) and pi.nix (build source filter).
# Update this when adding/removing workspace packages.
root:
[
  (root + "/packages/tui/package.json")
  (root + "/packages/ai/package.json")
  (root + "/packages/agent/package.json")
  (root + "/packages/coding-agent/package.json")
  (root + "/packages/mom/package.json")
  (root + "/packages/web-ui/package.json")
  (root + "/packages/pods/package.json")
  (root + "/packages/web-ui/example/package.json")
  (root + "/packages/coding-agent/examples/extensions/with-deps/package.json")
  (root + "/packages/coding-agent/examples/extensions/custom-provider-anthropic/package.json")
  (root + "/packages/coding-agent/examples/extensions/custom-provider-gitlab-duo/package.json")
  (root + "/packages/coding-agent/examples/extensions/custom-provider-qwen-cli/package.json")
  (root + "/packages/rescript-pi-extensions/package.json")
]
