/**
 * Claude Code look for the parts pi-claude-code-ui leaves alone:
 * - compact header: logo, version, model, directory
 * - footer: ~/.claude/statusline.sh output, then "-- INSERT -- ⏸ plan mode on"
 * - shift+tab toggles plan mode (pi-code binds it to ctrl+alt+p)
 * - ctrl+p / ctrl+n act as up / down in menus, dialogs and prompt history
 *
 * Uses pi-code (statusline, plan mode) and pi-vim-editor (mode); each is optional.
 */
import { CustomEditor, type ExtensionAPI, type ExtensionContext, VERSION } from "@earendil-works/pi-coding-agent";
import { isKeyRelease, matchesKey, truncateToWidth, wrapTextWithAnsi } from "@earendil-works/pi-tui";
import { homedir } from "node:os";

const VIM_EDITOR = Symbol.for("pi-vim-editor");
// Remapped at the input level because some dialogs hardcode the arrow keys.
const REMAP = [
	["shift+tab", "\x1b[112;7u"], // ctrl+alt+p: plan mode
	["ctrl+p", "\x1b[A"], // up
	["ctrl+n", "\x1b[B"], // down
] as const;
const LOGO = ["▀█▀▀█▀", " █  █ ", " ▀  ▀▀"];
// Bright red from the terminal palette, as Claude Code's dark-ansi theme uses.
const brand = (text: string) => `\x1b[91m${text}\x1b[39m`;

export default function (pi: ExtensionAPI) {
	let planMode = false;
	let editor: any;
	let stopInput: (() => void) | undefined;

	pi.events.on("pi-code:plan-mode", (data) => {
		planMode = (data as { active?: boolean })?.active === true;
	});

	pi.on("session_shutdown", () => {
		stopInput?.();
		stopInput = undefined;
	});

	pi.on("session_start", (_event, ctx) => {
		if (ctx.mode !== "tui") return;

		// Keep a reference to the editor so the footer can read the vim mode.
		const previous = ctx.ui.getEditorComponent();
		ctx.ui.setEditorComponent((tui, theme, keybindings) => {
			editor = previous?.(tui, theme, keybindings) ?? new CustomEditor(tui, theme, keybindings);
			return editor;
		});

		stopInput?.();
		stopInput = ctx.ui.onTerminalInput((data) => {
			if (isKeyRelease(data)) return undefined;
			const key = REMAP.find(([from]) => matchesKey(data, from));
			return key ? { data: key[1] } : undefined;
		});

		const cwd = ctx.cwd.replace(homedir(), "~");
		ctx.ui.setHeader((_tui, theme) => ({
			invalidate() {},
			render(width: number): string[] {
				const info = [
					`${theme.bold("pi")} ${theme.fg("dim", `v${VERSION}`)}`,
					theme.fg("dim", modelLabel(ctx)),
					theme.fg("dim", cwd),
				];
				return ["", ...LOGO.map((row, i) => truncateToWidth(` ${brand(row)}   ${info[i]}`, width)), ""];
			},
		}));

		ctx.ui.setFooter((tui, theme, data) => {
			const dispose = data.onBranchChange(() => tui.requestRender());
			return {
				dispose,
				invalidate() {},
				render(width: number): string[] {
					const statuses = new Map(data.getExtensionStatuses());
					const statusline = statuses.get("pi-code-status") ?? "";
					statuses.delete("pi-code-status");
					statuses.delete("plan-mode");

					// pi-code joins the script's two rows with a space. Row one ends with the blue
					// directory; the branch can be blue too, but " | " follows it.
					const rows = statusline.replace(/(\x1b\[34m[^\x1b]*\x1b\[0m) (?!\|)/, "$1\n").split("\n");
					// The script reruns only after a turn, so a new session name would show up late.
					const name = pi.getSessionName();
					if (name && rows.length > 1) {
						rows[1] = `\x1b[1;36m${name}\x1b[0m | ${rows[1].replace(/^\x1b\[1;36m[^\x1b]*\x1b\[0m \| /, "")}`;
					}
					const lines = rows.flatMap((row) => wrapTextWithAnsi(recolor(row), Math.max(1, width - 2)));

					const vim = editor?.[VIM_EDITOR]?.status();
					const mode = [
						vim && vim.label.toUpperCase() !== "NORMAL" ? theme.fg("dim", `-- ${vim.label.toUpperCase()} --`) : "",
						planMode
							? theme.fg("accent", "⏸ plan mode on") + theme.fg("dim", " (shift+tab to cycle)")
							: theme.fg("dim", "shift+tab for plan mode"),
						...statuses.values(),
					];
					lines.push(mode.filter(Boolean).join("  "));
					return lines.map((line) => truncateToWidth(`  ${line}`, width));
				},
			};
		});
	});
}

/** Dims the script's output, keeping color only on the session name, directory and limit percentages. */
function recolor(row: string): string {
	return row
		.split(/(\x1b\[[\d;]*m[^\x1b]*\x1b\[0m)/)
		.map((part) => {
			const text = part.replace(/\x1b\[[\d;]*m/g, "");
			if (!text) return "";
			if (part.startsWith("\x1b[1;36m")) return `\x1b[1;93m${text}\x1b[0m`; // session name
			// The branch can be blue like the directory, but starts with λ.
			const directory = part.startsWith("\x1b[34m") && !text.startsWith("λ");
			// Not bold: terminals often draw bold colors as bright ones.
			if (/^\x1b\[1;\d+m\d+%/.test(part)) return part.replace("[1;", "[");
			return directory ? part : `\x1b[2m${text}\x1b[0m`;
		})
		.join("");
}

function modelLabel(ctx: ExtensionContext): string {
	const model = ctx.model;
	if (!model || model.provider === "unknown") return "Not signed in · /login openai-codex";
	const plan = model.provider === "openai-codex" ? "ChatGPT plan" : model.provider;
	return `${model.name ?? model.id} · ${plan}`;
}
