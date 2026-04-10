/**
 * Integration test: verify a ReScript-compiled extension (.js) loads
 * through the jiti pipeline and correctly registers tools, commands,
 * and event handlers.
 *
 * This validates the full ReScript → JS → jiti → ExtensionRunner chain.
 */

import * as fs from "node:fs";
import * as os from "node:os";
import * as path from "node:path";
import { afterEach, beforeEach, describe, expect, it } from "vitest";
import { AuthStorage } from "../src/core/auth-storage.js";
import { discoverAndLoadExtensions } from "../src/core/extensions/loader.js";
import { ExtensionRunner } from "../src/core/extensions/runner.js";
import type { ExtensionActions, ExtensionContextActions } from "../src/core/extensions/types.js";
import { KeybindingsManager } from "../src/core/keybindings.js";
import { ModelRegistry } from "../src/core/model-registry.js";
import { SessionManager } from "../src/core/session-manager.js";

/**
 * Path to the ReScript-compiled test extension.
 * This file is built by `npx rescript build` in packages/rescript-pi-extensions/.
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

	const extensionActions: ExtensionActions = {
		sendMessage: () => {},
		sendUserMessage: () => {},
		appendEntry: () => {},
		setSessionName: () => {},
		getSessionName: () => undefined,
		setLabel: () => {},
		getActiveTools: () => [],
		getAllTools: () => [],
		setActiveTools: () => {},
		refreshTools: () => {},
		getCommands: () => [],
		setModel: async () => false,
		getThinkingLevel: () => "off",
		setThinkingLevel: () => {},
	};

	const extensionContextActions: ExtensionContextActions = {
		getModel: () => undefined,
		isIdle: () => true,
		getSignal: () => undefined,
		abort: () => {},
		hasPendingMessages: () => false,
		shutdown: () => {},
		getContextUsage: () => undefined,
		compact: () => {},
		getSystemPrompt: () => "",
	};

	it("loads a ReScript-compiled .js extension via jiti", async () => {
		// Copy compiled ReScript extension to the temp extensions dir
		fs.copyFileSync(RESCRIPT_EXTENSION_JS, path.join(extensionsDir, "test-rescript.js"));

		const result = await discoverAndLoadExtensions([], tempDir, tempDir);

		expect(result.errors).toHaveLength(0);
		expect(result.extensions).toHaveLength(1);
	});

	it("registers a tool with TypeBox schema from ReScript", async () => {
		fs.copyFileSync(RESCRIPT_EXTENSION_JS, path.join(extensionsDir, "test-rescript.js"));

		const result = await discoverAndLoadExtensions([], tempDir, tempDir);
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const tools = runner.getAllRegisteredTools();

		expect(tools.length).toBe(1);
		expect(tools[0].definition.name).toBe("rescript_search");
		expect(tools[0].definition.label).toBe("ReScript Search");
		expect(tools[0].definition.description).toBe("A search tool defined in ReScript");
		// Verify the TypeBox schema was constructed correctly
		expect(tools[0].definition.parameters).toBeDefined();
		expect(tools[0].definition.parameters.properties).toHaveProperty("query");
		expect(tools[0].definition.parameters.properties).toHaveProperty("limit");
	});

	it("registers a command from ReScript", async () => {
		fs.copyFileSync(RESCRIPT_EXTENSION_JS, path.join(extensionsDir, "test-rescript.js"));

		const result = await discoverAndLoadExtensions([], tempDir, tempDir);
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const commands = runner.getRegisteredCommands();

		expect(commands.length).toBe(1);
		expect(commands[0].name).toBe("rescript-hello");
		expect(commands[0].description).toBe("A command defined in ReScript");
	});

	it("registers event handlers from ReScript", async () => {
		fs.copyFileSync(RESCRIPT_EXTENSION_JS, path.join(extensionsDir, "test-rescript.js"));

		const result = await discoverAndLoadExtensions([], tempDir, tempDir);
		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);

		runner.bind(extensionActions, extensionContextActions, defaultKeybindings);

		expect(runner.hasHandlers("agent_start")).toBe(true);
		expect(runner.hasHandlers("agent_end")).toBe(true);
	});

	it("loads the extension via explicit configuredPaths", async () => {
		// Test loading by explicit path instead of discovery
		const result = await discoverAndLoadExtensions([RESCRIPT_EXTENSION_JS], tempDir, tempDir);

		expect(result.errors).toHaveLength(0);
		expect(result.extensions).toHaveLength(1);

		const runner = new ExtensionRunner(result.extensions, result.runtime, tempDir, sessionManager, modelRegistry);
		const tools = runner.getAllRegisteredTools();
		expect(tools[0].definition.name).toBe("rescript_search");
	});
});
