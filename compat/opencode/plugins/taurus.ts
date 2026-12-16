import { spawn, type ChildProcess } from "node:child_process";
import { homedir } from "node:os";
import { resolve } from "node:path";

const DEFAULT_TIMEOUT_MS = 5_000;
const MAX_OUTPUT_BYTES = 8_192;

type GuardOptions = {
    guardPath?: string;
    python?: string;
    profile?: string;
    timeoutMs?: number;
};

type GuardResult =
    | { allowed: true }
    | { allowed: false; reason: string };

const rejection = (reason: string): GuardResult => ({ allowed: false, reason });

function selectInterpreter(): string {
    const configured = process.env.TAURUS_PYTHON;
    if (configured) return configured;
    return process.platform === "win32" ? "python" : "python3";
}

function configDirectory(): string {
    const xdg = process.env.XDG_CONFIG_HOME;
    if (xdg) return resolve(xdg, "opencode");
    return resolve(homedir(), ".config", "opencode");
}

function defaultGuardPath(): string {
    const root = process.env.TAURUS_ROOT ?? resolve(configDirectory(), "taurus");
    return resolve(root, "hooks", "guard-git.py");
}

export async function runTaurusGuard(
    command: unknown,
    cwd: string | undefined,
    options: GuardOptions = {},
): Promise<GuardResult> {
    if (typeof command !== "string" || command.length === 0 || !cwd) {
        return rejection("Taurus blocked the shell call because its command or working directory was unavailable.");
    }

    const timeoutMs = options.timeoutMs ?? DEFAULT_TIMEOUT_MS;
    const guardPath = options.guardPath ?? defaultGuardPath();
    const python = options.python ?? selectInterpreter();
    const profile = options.profile ?? "opencode";
    const payload = JSON.stringify({
        tool_name: "shell",
        tool_input: { command },
        cwd,
        taurus_strict: true,
    });

    return await new Promise<GuardResult>((settle) => {
        let settled = false;
        let stopping = false;
        let outputBytes = 0;
        let timer: ReturnType<typeof setTimeout> | undefined;
        const stderrChunks: Buffer[] = [];
        let child: ChildProcess;

        const finish = (result: GuardResult) => {
            if (settled) return;
            settled = true;
            if (timer) clearTimeout(timer);
            settle(result);
        };

        const stop = () => {
            if (stopping || !child) return;
            stopping = true;
            if (process.platform === "win32") {
                const taskkill = resolve(process.env.SystemRoot ?? "C:\\Windows", "System32", "taskkill.exe");
                try {
                    const cleanup = spawn(taskkill, ["/PID", String(child.pid), "/T", "/F"], {
                        shell: false,
                        stdio: "ignore",
                        windowsHide: true,
                    });
                    const cleanupTimer = setTimeout(() => {
                        cleanup.kill("SIGKILL");
                        child.kill("SIGKILL");
                    }, 1_000);
                    cleanup.once("close", () => clearTimeout(cleanupTimer));
                    cleanup.once("error", () => child.kill("SIGKILL"));
                } catch {
                    child.kill("SIGKILL");
                }
                return;
            }
            if (child.pid) {
                try {
                    process.kill(-child.pid, "SIGKILL");
                    return;
                } catch {
                    // The process may have already exited or failed to create its own group.
                }
            }
            child.kill("SIGKILL");
        };

        const consumeOutput = (chunk: Buffer) => {
            outputBytes += chunk.length;
            if (outputBytes > MAX_OUTPUT_BYTES) {
                stop();
                finish(rejection("Taurus guard exceeded its output limit; the shell call was blocked."));
            }
        };

        try {
            child = spawn(python, [guardPath, "--profile", profile], {
                cwd,
                detached: process.platform !== "win32",
                shell: false,
                stdio: ["pipe", "pipe", "pipe"],
                windowsHide: true,
            });
        } catch {
            finish(rejection("Taurus guard could not start; the shell call was blocked."));
            return;
        }

        timer = setTimeout(() => {
            stop();
            finish(rejection("Taurus guard timed out; the shell call was blocked."));
        }, timeoutMs);

        child.stdout?.on("data", consumeOutput);
        child.stderr?.on("data", (chunk: Buffer) => {
            consumeOutput(chunk);
            if (outputBytes <= MAX_OUTPUT_BYTES) stderrChunks.push(chunk);
        });
        child.on("error", () => {
            finish(rejection("Taurus guard could not run; the shell call was blocked."));
        });
        child.on("close", (code) => {
            if (code === 0) {
                finish({ allowed: true });
            } else {
                finish(rejection(
                    Buffer.concat(stderrChunks).toString("utf8").trim()
                    || "Taurus guard rejected the shell command.",
                ));
            }
        });
        child.stdin?.on("error", () => {
            stop();
            finish(rejection("Taurus guard could not receive its input; the shell call was blocked."));
        });
        child.stdin?.end(payload);
    });
}

async function guardOrThrow(command: unknown, cwd: string | undefined) {
    const result = await runTaurusGuard(command, cwd);
    if (!result.allowed) throw new Error(result.reason);
}

export default {
    id: "taurus.guard",
    async setup(ctx: any) {
        await ctx.tool.hook("execute.before", async (event: any) => {
            if (event.tool !== "shell" && event.tool !== "bash") return;

            const input = event.input ?? {};
            if (typeof input.command !== "string" || input.command.length === 0) return;

            const base = ctx.location?.directory ?? process.cwd();
            const cwd = typeof input.workdir === "string" && input.workdir
                ? resolve(base, input.workdir)
                : base;
            await guardOrThrow(input.command, cwd);
        });
    },
    async server({ directory }: { directory: string }) {
        return {
            "tool.execute.before": async (input: any, output: any) => {
                if (input.tool !== "bash" && input.tool !== "shell") return;

                const args = output.args ?? {};
                if (typeof args.command !== "string" || args.command.length === 0) return;

                const cwd = typeof args.workdir === "string" && args.workdir
                    ? resolve(directory, args.workdir)
                    : directory;
                await guardOrThrow(args.command, cwd);
            },
        };
    },
};
