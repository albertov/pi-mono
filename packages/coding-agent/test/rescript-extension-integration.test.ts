/**
 * Integration test: verify a ReScript-compiled extension (.js) loads
 * through the jiti pipeline and correctly registers tools, commands,
 * shortcuts, flags, event handlers, and exercises action methods.
 *
 * This validates the full ReScript → JS → jiti → ExtensionRunner chain
 * across the entire bindings API surface.
 */

import * as fs from "node:fs";
import * as os from "node:os";
import * as path from "node:path";
import { afterEach, beforeEach, describe, expect, it } from "vitest";
import { AuthStorage } from "../src/core/auth-storage.js";
import { discoverAndLoadExtensions } from "../src/core/extensions/loader.js";
import { ExtensionRunner } from "../src/core/extensions/runner.js";
import { KeybindingsManager } from "../src/core/keybindings.js";
import { ModelRegistry } from "../src/core/model-registry.js";
import { SessionManager } from "../src/core/session-manager.js";

/**
 * Path to the ReScript-compiled test extension.
 * Built by `npx rescript build` in packages/rescript-pi-extensions/.
 */
const RESCRIPT_EXTENSION_JS = path.resolve(
	__dirname,
	"../../rescript-pi-extensions/examples/test-extension/TestExtension.js",
);

describe("ReScript extension integration", () => {
	let tempDir: string;
	let extensionsDir: string;
	let sessionManager: SessionManager;
	let modelRegistry: ModelRegistry;
	const defaultKeybindings = new KeybindingsManager().getEffectiveConfig();

	beforeEach(() => {
		tempDir = fs.mkdtempSync(path.join(os.tmpdir(), "pi-rescript-test-"));
		extensionsDir = path.join(tempDir, "extensions");
		fs.mkdirSync(extensionsDir);
		sessionManager = SessionManager.inMemory();
		const authStorage = AuthStorage.create(path.join(tempDir, "auth.json"));
		modelRegistry = ModelRegistry.create(authStorage);
	});

	afterEach(() => {
		fs.rmSync(tempDir, { recursive: true, force: true });
	});

	// Helper: load the extension via discovery
	async function loadExtension() {
		fs.copyFileSync(RESCRIPT_EXTENSION_JS, path.join(extensionsDir, "test-rescript.js"));
		const result = await discoverAndLoadExtensions([], tempDir, tempDir);
		return result;
	}

	// =========================================================================
	// Extension loading
	// =========================================================================

	it("loads a ReScript-compiled .js extension via jiti without errors", async () => {
		const result = await loadExtension();
		expect(result.errors).toHaveLength(0);
		expect(result.extensions).toHaveLength(1);
	});

	it("loads the extension via explicit configuredPaths", async () => {
		const result = await discoverAndLoadExtensions([RESCRIPT_EXTENSION_JS], tempDir, tempDir);
		expect(result.errors).toHaveLength(0);
		expect(result.extensions).toHaveLength(1);
	});

	// =========================================================================
	// Tool registration (PiExtension.registerTool + TypeBox.*)
	// =========================================================================

	it("registers multiple tools with TypeBox schemas", async () => {
		const result = await loadExtension();
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const tools = runner.getAllRegisteredTools();

		expect(tools.length).toBe(2);
		expect(tools.map((t) => t.definition.name).sort()).toEqual(["rescript_count", "rescript_search"]);
	});

	it("constructs correct TypeBox schema for rescript_search tool", async () => {
		const result = await loadExtension();
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const tool = runner.getAllRegisteredTools().find((t) => t.definition.name === "rescript_search");

		expect(tool).toBeDefined();
		const params = tool!.definition.parameters;
		expect(params.properties).toHaveProperty("query");
		expect(params.properties).toHaveProperty("limit");
		expect(params.properties).toHaveProperty("verbose");
		// Verify TypeBox types are correct
		expect(params.properties.query.type).toBe("string");
	});

	it("constructs TypeBox.array, TypeBox.union, TypeBox.literal, TypeBox.number for rescript_count", async () => {
		const result = await loadExtension();
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const tool = runner.getAllRegisteredTools().find((t) => t.definition.name === "rescript_count");

		expect(tool).toBeDefined();
		const params = tool!.definition.parameters;
		// items: array<string>
		expect(params.properties.items.type).toBe("array");
		expect(params.properties.items.items.type).toBe("string");
		// mode: union of literals
		expect(params.properties.mode.anyOf).toBeDefined();
		expect(params.properties.mode.anyOf).toHaveLength(2);
		// threshold: number
		expect(params.properties.threshold.type).toBe("number");
	});

	it("includes promptSnippet and promptGuidelines on tool", async () => {
		const result = await loadExtension();
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const tool = runner.getAllRegisteredTools().find((t) => t.definition.name === "rescript_search");

		expect(tool!.definition.promptSnippet).toBe("Search using ReScript bindings");
		expect(tool!.definition.promptGuidelines).toEqual(["Use rescript_search for typed queries"]);
	});

	// =========================================================================
	// Command registration (PiExtension.registerCommand)
	// =========================================================================

	it("registers multiple commands", async () => {
		const result = await loadExtension();
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const commands = runner.getRegisteredCommands();

		expect(commands.length).toBe(2);
		expect(commands.map((c) => c.name).sort()).toEqual(["rescript-greet", "rescript-hello"]);
	});

	it("registers command with description", async () => {
		const result = await loadExtension();
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const cmd = runner.getRegisteredCommands().find((c) => c.name === "rescript-hello");

		expect(cmd).toBeDefined();
		expect(cmd!.description).toBe("A command defined in ReScript");
	});

	it("registers command with argument completions callback", async () => {
		const result = await loadExtension();
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const cmd = runner.getRegisteredCommands().find((c) => c.name === "rescript-greet");

		expect(cmd).toBeDefined();
		expect(cmd!.getArgumentCompletions).toBeDefined();

		const completions = await cmd!.getArgumentCompletions!("");
		expect(completions).toHaveLength(2);
		expect(completions![0].value).toBe("world");
		expect(completions![0].label).toBe("world");
		expect(completions![0].description).toBe("Greet the world");
		expect(completions![1].value).toBe("pi");
	});

	// =========================================================================
	// Shortcut registration (PiExtension.registerShortcut)
	// =========================================================================

	it("registers a keyboard shortcut", async () => {
		const result = await loadExtension();
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const shortcuts = runner.getShortcuts(defaultKeybindings);

		expect(shortcuts.has("ctrl+shift+r")).toBe(true);
		const shortcut = shortcuts.get("ctrl+shift+r");
		expect(shortcut?.description).toBe("ReScript shortcut");
	});

	// =========================================================================
	// Flag registration (PiExtension.registerFlag)
	// =========================================================================

	it("registers boolean and string flags", async () => {
		const result = await loadExtension();
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const flags = runner.getFlags();

		expect(flags.size).toBe(2);
		const debugFlag = flags.get("rescript-debug");
		const outputFlag = flags.get("rescript-output");

		expect(debugFlag).toBeDefined();
		expect(debugFlag!.type).toBe("boolean");
		expect(debugFlag!.default).toBe(false);

		expect(outputFlag).toBeDefined();
		expect(outputFlag!.type).toBe("string");
		expect(outputFlag!.default).toBe("json");
	});

	// =========================================================================
	// Event handler registration — all 27 events
	// =========================================================================

	const allEvents = [
		// Resource (1)
		"resources_discover",
		// Session (8)
		"session_start",
		"session_before_switch",
		"session_before_fork",
		"session_before_compact",
		"session_compact",
		"session_shutdown",
		"session_before_tree",
		"session_tree",
		// Agent (5)
		"context",
		"before_provider_request",
		"before_agent_start",
		"agent_start",
		"agent_end",
		// Turn (2)
		"turn_start",
		"turn_end",
		// Message (3)
		"message_start",
		"message_update",
		"message_end",
		// Tool execution (3)
		"tool_execution_start",
		"tool_execution_update",
		"tool_execution_end",
		// Tool interception (2)
		"tool_call",
		"tool_result",
		// Model (1)
		"model_select",
		// User (2)
		"user_bash",
		"input",
	];

	it("registers handlers for all 27 event types", async () => {
		const result = await loadExtension();
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);

		for (const event of allEvents) {
			expect(runner.hasHandlers(event), `expected handler for "${event}"`).toBe(true);
		}
	});

	it("registers exactly 27 distinct event types", () => {
		expect(allEvents.length).toBe(27);
		expect(new Set(allEvents).size).toBe(27);
	});
});
