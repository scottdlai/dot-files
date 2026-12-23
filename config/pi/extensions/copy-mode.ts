/**
 * tmux-style copy mode over the transcript, opened by the "copy-mode:open" event
 * (ctrl+x [ in pi-prefix.json).
 *
 * Uses the copy mode inside pi-tmux-scrollback. That package's own extension is switched off in
 * settings.json: it only opens from a tmux binding, and only inside tmux.
 */
import { type ExtensionAPI, type ExtensionContext, getAgentDir } from "@earendil-works/pi-coding-agent";
import type { TUI } from "@earendil-works/pi-tui";
import { join } from "node:path";

const NAME = "copy-mode";
const SRC = join(getAgentDir(), "npm/node_modules/pi-tmux-scrollback/src");

export default function (pi: ExtensionAPI) {
	let ctx: ExtensionContext | undefined;
	let tui: TUI | undefined;
	let active: { handle(data: string): boolean; exit(): void } | undefined;
	let stopInput: (() => void) | undefined;

	async function open() {
		if (!ctx || !tui || active) return;
		const ui = ctx.ui;
		try {
			const { piScreen } = await import(join(SRC, "pi-screen.ts"));
			const { startNativeCopyMode } = await import(join(SRC, "native.ts"));
			const screen = piScreen(tui);
			if (!screen) {
				ui.notify("Copy mode needs fullscreen mode, or this pi version changed its internals", "warning");
				return;
			}
			active = startNativeCopyMode(
				{
					screen,
					setStatus: (text: string | undefined) => ui.setStatus(NAME, text),
					// Also fill the tmux paste buffer.
					setTmuxBuffer: async (text: string) => {
						if (process.env.TMUX) await pi.exec("tmux", ["set-buffer", "--", text]);
					},
				},
				() => {
					active = undefined;
				},
			);
		} catch (error) {
			ui.notify(`Copy mode failed: ${error}`, "error");
		}
	}

	pi.events.on("copy-mode:open", () => void open());

	pi.on("session_start", (_event, context) => {
		if (context.mode !== "tui") return;
		ctx = context;
		// A widget factory is how extensions get pi's TUI object.
		context.ui.setWidget(NAME, (t) => {
			tui = t;
			return { render: () => [], invalidate() {} };
		});
		stopInput?.();
		stopInput = context.ui.onTerminalInput((data) => (active?.handle(data) ? { consume: true } : undefined));
	});

	pi.on("session_shutdown", () => {
		active?.exit();
		stopInput?.();
		stopInput = undefined;
		ctx = undefined;
		tui = undefined;
	});
}
