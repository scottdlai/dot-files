/**
 * Claude Code look for the parts pi-claude-code-ui leaves alone:
 * - compact header: logo, version, model, directory
 * - footer: native Pi session stats in two rows, then vim and plan modes
 * - shift+tab toggles plan mode (pi-code binds it to ctrl+alt+p)
 * - ctrl+p / ctrl+n act as up / down in menus, dialogs and prompt history
 *
 * Uses pi-code (plan mode) and pi-vim-editor (mode); each is optional.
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
const ansi = (code: number, text: string) => `\x1b[${code}m${text}\x1b[0m`;
const lineCount = (text: unknown) => typeof text === "string" && text ? text.split("\n").length : 0;
const usageColor = (percent: number) => percent >= 80 ? 31 : percent >= 50 ? 33 : 32;
const windows = [["5h", 300, "5h"], ["wk", 10080, "7d"]] as const;
type Limit = { percent: number; reset?: number };

export default function (pi: ExtensionAPI) {
	let planMode = false;
	let editor: any;
	let stopInput: (() => void) | undefined;
	let redraw: (() => void) | undefined;
	let started = Date.now();
	let added = 0;
	let removed = 0;
	let limits = new Map<number, Limit>();
	let expiryTimer: ReturnType<typeof setTimeout> | undefined;

	pi.registerCommand("clear", {
		description: "Start a fresh conversation",
		handler: async (_args, ctx) => {
			await ctx.newSession();
		},
	});

	function refreshLimits() {
		clearTimeout(expiryTimer);
		const now = Date.now();
		for (const [minutes, limit] of limits) {
			if (limit.reset !== undefined && limit.reset <= now) limits.delete(minutes);
		}
		const next = Math.min(...Array.from(limits.values(), (limit) => limit.reset ?? Infinity));
		if (Number.isFinite(next)) expiryTimer = setTimeout(refreshLimits, Math.min(next - now, 2 ** 31 - 1));
		redraw?.();
	}

	pi.events.on("pi-code:plan-mode", (data) => {
		planMode = (data as { active?: boolean })?.active === true;
		redraw?.();
	});

	pi.on("tool_result", (event) => {
		if (!redraw || event.isError) return;
		if (event.toolName === "write") added += lineCount(event.input.content);
		if (event.toolName === "edit" && Array.isArray(event.input.edits)) {
			for (const edit of event.input.edits) {
				added += lineCount(edit.newText);
				removed += lineCount(edit.oldText);
			}
		}
	});

	pi.on("after_provider_response", (event) => {
		if (!redraw) return;
		let updated = false;
		for (const [, minutes, header] of windows) {
			const prefix = `anthropic-ratelimit-unified-${header}`;
			const number = (key: string) => Number(event.headers[`${prefix}-${key}`]?.trim() || NaN);
			const utilization = number("utilization");
			const cap = number("limit");
			const percent = 100 * (Number.isFinite(utilization) ? utilization : cap > 0 ? 1 - number("remaining") / cap : NaN);
			const reset = event.headers[`${prefix}-reset`] ?? event.headers[`${prefix}-resets-at`];
			updated = saveLimit(limits, minutes, percent, reset && (/^\d+$/.test(reset) ? Number(reset) * 1000 : Date.parse(reset))) || updated;
		}
		if (updated) refreshLimits();
	});

	pi.on("provider_stream_event", (event, ctx) => {
		if (!redraw || event.provider !== ctx.model?.provider) return;
		const data = event.data as { type?: string; rate_limits?: { primary?: CodexLimit; secondary?: CodexLimit } } | null;
		if (data?.type !== "codex.rate_limits") return;
		let updated = false;
		for (const window of [data.rate_limits?.primary, data.rate_limits?.secondary]) {
			if (!window) continue;
			const reset = typeof window.reset_at === "number" ? window.reset_at * 1000 : undefined;
			updated = saveLimit(limits, window.window_minutes, window.used_percent, reset) || updated;
		}
		if (updated) refreshLimits();
	});

	pi.on("model_select", (event) => {
		if (event.model.provider !== event.previousModel?.provider) limits.clear();
		refreshLimits();
	});
	pi.on("thinking_level_select", () => redraw?.());

	pi.on("session_shutdown", () => {
		clearTimeout(expiryTimer);
		redraw = undefined;
		stopInput?.();
		stopInput = undefined;
	});

	pi.on("session_start", (_event, ctx) => {
		if (ctx.mode !== "tui") return;
		started = Date.now();
		added = removed = 0;
		limits.clear();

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
			const requestRender = () => tui.requestRender();
			redraw = requestRender;
			const unsubscribe = data.onBranchChange(requestRender);
			return {
				dispose() {
					unsubscribe();
					if (redraw === requestRender) redraw = undefined;
				},
				invalidate() {},
				render(width: number): string[] {
					const statuses = new Map(data.getExtensionStatuses());
					statuses.delete("pi-code-status");
					statuses.delete("plan-mode");

					const branch = data.getGitBranch();
					const directory = cwd.split("/").slice(-3).join("/");
					const location = [branch && ansi(2, `λ ${branch}`), ansi(2, `+${added} -${removed}`), ansi(34, directory)];
					const name = pi.getSessionName()?.replace(/[\x00-\x1f\x7f]/g, "");
					const model = ctx.model?.name ?? ctx.model?.id;
					const effort = ctx.thinkingLevel === "minimal" ? "low" : ctx.thinkingLevel;
					const percent = ctx.getContextUsage()?.percent;
					const blocks = percent == null ? 0 : Math.max(0, Math.min(10, Math.round(Math.trunc(percent) / 10)));
					const now = Date.now();
					const session = [
						name && `\x1b[1;93m${name}\x1b[0m`,
						ansi(2, elapsed(Math.floor((now - started) / 1000))),
						model && ansi(2, effort && effort !== "off" ? `${model} ${effort}` : model),
						percent != null && ansi(2, `${"▓".repeat(blocks)}${"░".repeat(10 - blocks)} ${Math.trunc(percent)}%`),
						...windows.map(([label, minutes]) => formatLimit(label, limits.get(minutes), now)),
					];
					const lines = [location, session].flatMap((row) =>
						wrapTextWithAnsi(row.filter(Boolean).join(" | "), Math.max(1, width - 2)),
					);

					const vim = editor?.[VIM_EDITOR]?.status();
					const mode = [
						vim && vim.label.toUpperCase() !== "NORMAL" ? theme.fg("dim", `-- ${vim.label.toUpperCase()} --`) : "",
						planMode
							? theme.fg("accent", "⏸ plan mode on") + theme.fg("dim", " (shift+tab to exit)")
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

type CodexLimit = { window_minutes?: number; used_percent?: number; reset_at?: number };

function saveLimit(limits: Map<number, Limit>, minutes: unknown, percent: unknown, reset?: unknown): boolean {
	if ((minutes !== 300 && minutes !== 10080) || typeof percent !== "number" || !Number.isFinite(percent)) return false;
	limits.set(minutes, {
		percent: Math.trunc(Math.max(0, Math.min(100, percent))),
		reset: typeof reset === "number" && Number.isFinite(reset) ? reset : undefined,
	});
	return true;
}

function elapsed(seconds: number): string {
	if (seconds >= 3600) return `${Math.floor(seconds / 3600)}h${Math.floor(seconds % 3600 / 60)}m`;
	if (seconds >= 60) return `${Math.floor(seconds / 60)}m`;
	return `${seconds}s`;
}

function formatLimit(label: string, limit: Limit | undefined, now: number): string {
	if (!limit || (limit.reset !== undefined && limit.reset <= now)) return "";
	const left = limit.reset === undefined ? 0 : Math.floor((limit.reset - now) / 1000);
	const remaining = left >= 86400 ? `${Math.floor(left / 86400)}d${Math.floor(left % 86400 / 3600)}h`
		: left >= 3600 ? elapsed(left) : `${Math.ceil(left / 60)}m`;
	return `${ansi(2, label)} ${ansi(usageColor(limit.percent), `${limit.percent}%`)}${left ? ` ${ansi(2, remaining)}` : ""}`;
}

function modelLabel(ctx: ExtensionContext): string {
	const model = ctx.model;
	if (!model || model.provider === "unknown") return "Not signed in · /login openai-codex";
	const plan = model.provider === "openai-codex" ? "ChatGPT plan" : model.provider;
	return `${model.name ?? model.id} · ${plan}`;
}
