/**
 * Two additions to pi-permission-system (rules are in ../permissions.json).
 *
 * 1. pi-code runs subagents as separate pi processes with no UI. Naming the parent
 *    session makes their prompts show up here instead of being denied.
 * 2. The shared path_write rule allows workspace file tools. Ask separately
 *    before shell output redirects so the read-only command allowlist cannot
 *    silently turn a command into a write.
 */
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const SHELL_TOOLS = new Set(["bash", "monitor"]);

/** Conservative: even a quoted '>' may prompt. Only exempt obvious output sinks. */
export function hasOutputRedirect(command: string): boolean {
	const rest = command.replace(/>>?[ \t]*\/dev\/null(?=[\s;|&)]|$)/g, " ").replace(/>&[12-](?=[\s;|&)]|$)/g, " ");
	return rest.includes(">");
}

export default function (pi: ExtensionAPI) {
	pi.on("session_start", (_event, ctx) => {
		if (process.env.PI_CODE_SUBAGENT) return;
		process.env.PI_SUBAGENT_PARENT_SESSION = ctx.sessionManager.getSessionId();
	});

	pi.on("tool_call", async (event, ctx) => {
		if (!SHELL_TOOLS.has(event.toolName)) return;
		const command = String((event.input as { command?: unknown }).command ?? "");
		if (!hasOutputRedirect(command)) return;
		if (ctx.hasUI && (await ctx.ui.confirm("Shell output redirection. Run it?", command, { blockedKind: "permission" }))) return;
		return {
			block: true,
			reason: ctx.hasUI
				? "The user denied this command."
				: "Blocked: shell output redirection requires interactive approval. Use the file tools for workspace edits.",
		};
	});
}
