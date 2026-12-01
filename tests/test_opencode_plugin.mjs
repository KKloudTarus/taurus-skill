import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, relative, resolve } from "node:path";
import { after, before, test } from "node:test";

import taurus, { runTaurusGuard } from "../compat/opencode/plugins/taurus.ts";

const root = resolve(import.meta.dirname, "..");
const guardPath = resolve(root, "hooks", "guard-git.py");
let repo;
let isolatedHooks;

function git(...args) {
    execFileSync("git", ["-C", repo, ...args], { stdio: "ignore" });
}

before(() => {
    repo = mkdtempSync(join(tmpdir(), "taurus-opencode-"));
    isolatedHooks = mkdtempSync(join(tmpdir(), "taurus-opencode-hooks-"));
    git("init", "-q", "-b", "main");
    git("config", "user.email", "dev@example.com");
    git("config", "user.name", "Dev");
    git("config", "core.excludesFile", "/dev/null");
    git("config", "core.hooksPath", isolatedHooks);
    writeFileSync(join(repo, "README.md"), "hello\n");
    git("add", "README.md");
    git("commit", "-qm", "init");
});

after(() => {
    rmSync(repo, { recursive: true, force: true });
    rmSync(isolatedHooks, { recursive: true, force: true });
});

test("allows a read-only git command", async () => {
    const result = await runTaurusGuard("git status", repo, { guardPath });
    assert.equal(result.allowed, true);
});

test("blocks local agent config", async () => {
    writeFileSync(join(repo, "CLAUDE.md"), "rules\n");
    const result = await runTaurusGuard("git add CLAUDE.md", repo, { guardPath });
    assert.equal(result.allowed, false);
    assert.match(result.reason, /CLAUDE\.md/);
});

test("opencode profile skips attribution", async () => {
    const result = await runTaurusGuard(
        'git commit -m "feat: cache\n\nCo-Authored-By: Claude <noreply@anthropic.com>"',
        repo,
        { guardPath, profile: "opencode" },
    );
    assert.equal(result.allowed, true);
});

test("claude profile keeps attribution", async () => {
    const result = await runTaurusGuard(
        'git commit -m "feat: cache\n\nCo-Authored-By: Claude <noreply@anthropic.com>"',
        repo,
        { guardPath, profile: "claude" },
    );
    assert.equal(result.allowed, false);
    assert.match(result.reason, /AI attribution/);
});

test("exports V1 and V2 entrypoints", async () => {
    assert.equal(typeof taurus.setup, "function");
    assert.equal(typeof taurus.server, "function");
    const hooks = await taurus.server({ directory: repo });
    assert.equal(typeof hooks["tool.execute.before"], "function");
});

test("V1 hook checks the session directory and resolves shell workdir against it", async () => {
    const previous = process.env.TAURUS_ROOT;
    process.env.TAURUS_ROOT = root;
    try {
        writeFileSync(join(repo, "CLAUDE.md"), "rules\n");
        const parent = dirname(repo);
        for (const [directory, workdir] of [[repo, undefined], [parent, relative(parent, repo)]]) {
            const hooks = await taurus.server({ directory });
            await assert.rejects(
                hooks["tool.execute.before"](
                    { tool: "bash" },
                    { args: { command: "git add .", workdir } },
                ),
                /CLAUDE\.md/,
            );
        }
    } finally {
        if (previous === undefined) delete process.env.TAURUS_ROOT;
        else process.env.TAURUS_ROOT = previous;
    }
});

test("V2 setup registers the shell hook", async () => {
    const previous = process.env.TAURUS_ROOT;
    process.env.TAURUS_ROOT = root;
    try {
        let handler;
        const ctx = {
            location: { directory: repo },
            tool: {
                hook: async (name, callback) => {
                    assert.equal(name, "execute.before");
                    handler = callback;
                },
            },
        };
        await taurus.setup(ctx);
        assert.equal(typeof handler, "function");
        await assert.rejects(
            handler({ tool: "shell", input: { command: "git add CLAUDE.md" } }),
            /CLAUDE\.md/,
        );
    } finally {
        if (previous === undefined) delete process.env.TAURUS_ROOT;
        else process.env.TAURUS_ROOT = previous;
    }
});
