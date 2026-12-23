/**
 * Keeps the last reply in a private temp file, so ../pi-editor can show it below the draft
 * when ctrl+g opens nvim (like Claude Code's externalEditorContext).
 */
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

export default function (pi: ExtensionAPI) {
	let dir: string | undefined;

	/** Returns whether the message was a reply with text. */
	function save(message: any): boolean {
		if (!dir || message?.role !== "assistant" || !Array.isArray(message.content)) return false;
		const text = message.content
			.map((part: any) => (part.type === "text" ? part.text : ""))
			.join("")
			.trim();
		if (!text) return false;
		try {
			writeFileSync(join(dir, "reply.md"), `${text}\n`, { mode: 0o600 });
		} catch {
			// Only context for the editor; never worth interrupting a session.
		}
		return true;
	}

	function restore(ctx: ExtensionContext) {
		if (!dir) return;
		rmSync(join(dir, "reply.md"), { force: true });
		for (const entry of ctx.sessionManager.getBranch().slice().reverse()) {
			if (entry.type === "message" && save(entry.message)) return;
		}
	}

	pi.on("session_start", (_event, ctx) => {
		if (ctx.mode !== "tui") return;
		dir ??= mkdtempSync(join(tmpdir(), "pi-reply-"));
		process.env.PI_LAST_REPLY_FILE = join(dir, "reply.md");
		restore(ctx);
	});
	pi.on("session_tree", (_event, ctx) => restore(ctx));
	pi.on("message_end", (event) => {
		save(event.message);
	});
	pi.on("session_shutdown", () => {
		if (dir) rmSync(dir, { recursive: true, force: true });
		dir = undefined;
	});
}
