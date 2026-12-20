// Run native clients against a loopback-only streaming provider.
import assert from "node:assert/strict";
import { execFile, spawn } from "node:child_process";
import { once } from "node:events";
import { mkdir, mkdtemp, rm, writeFile } from "node:fs/promises";
import { createServer } from "node:http";
import { createInterface } from "node:readline";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const home = await mkdtemp(join(tmpdir(), "agent hooks "));
const env = { HOME: home, PATH: process.env.PATH, TERM_PROGRAM: "fixture-terminal" };
const hostMarker = "synthetic-host-7f3c9d2e";
const requests = [];
const server = createServer(reply);
try {
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  const endpoint = `http://127.0.0.1:${server.address().port}/v1`;
  await installFixtures(endpoint);
  await check("claude", ["-p", "Hello"], {
    ANTHROPIC_BASE_URL: new URL(endpoint).origin,
    ANTHROPIC_API_KEY: "fixture",
    CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC: "1",
  });
  // The temporary HOME contains only the test checkout's hook.
  await check("codex", ["exec", "--skip-git-repo-check", "--dangerously-bypass-hook-trust",
    "-c", 'model_provider="fixture"',
    "-c", `model_providers.fixture={name="fixture",base_url="${endpoint}",wire_api="responses"}`, "Hello"]);
  await check("opencode", ["run", "--standalone", "--model", "fixture/test", "Hello"]);
  await checkSharedServer();
  await check("pi", ["--offline", "--no-session", "--model", "fixture/test", "-p", "Hello"]);
} finally {
  server.close();
  await rm(home, { recursive: true, force: true });
}

async function check(command, args, extraEnv) {
  requests.length = 0;
  const run = promisify(execFile)(command, args, { cwd: home, env: { ...env, ...extraEnv }, timeout: 20000 });
  run.child.stdin.end();
  try {
    await run;
  } catch (error) {
    // For Claude and Codex the fixture stops at the outbound request.
    if (error.code !== 1 || !requests.length || !["claude", "codex"].includes(command)) throw error;
  }
  const request = requests.find(body => body.split("fixture-terminal").length === 2);
  assert.ok(request, `${command} should include terminal context once`);
  assert.equal(request.split(hostMarker).length, 2, `${command} should include host context once`);
  assert.equal(request.split("Host:").length, 2, `${command} should include a Host: line once`);
  console.log(`${command} injected session context`);
}

async function checkSharedServer() {
  // Run an isolated server without changing the user's background service.
  const service = spawn("opencode", ["serve", "--hostname", "127.0.0.1", "--port", "0"], {
    cwd: home, env: { ...env, HC_TERMINAL_ID: "server-only", OPENCODE_SERVER_PASSWORD: "fixture" },
    timeout: 20000,
  });
  try {
    const lines = createInterface({ input: service.stdout });
    const [line] = await once(lines, "line", { signal: AbortSignal.timeout(10000) });
    const [url] = line.match(/http:\/\/127\.0\.0\.1:\d+/);
    requests.length = 0;
    const project = join(home, "Dev");
    await mkdir(project);
    // Give the real TUI a pseudo-terminal. End it after the mock response.
    const command = `stty cols 120 rows 36; exec opencode --server ${url} --prompt Hello`;
    const tui = promisify(execFile)("python3", [
      "-c", "import pty, sys; pty.spawn(sys.argv[1:])", "/bin/sh", "-c", command,
    ], {
      cwd: project, timeout: 10000,
      env: { ...env, OPENCODE_SERVER_PASSWORD: "fixture", TERM: "xterm-256color", TERM_PROGRAM: "rex", SHELL: "/bin/sh", LANG: "en_US.UTF-8" },
    });
    const stop = setTimeout(() => tui.child.stdin.write("\x03\x03"), 4000);
    try {
      await tui;
    } finally {
      clearTimeout(stop);
    }
    const main = requests.map(JSON.parse).find(({ messages }) =>
      messages.some(m => m.role === "user" && m.content === "Hello"));
    assert.ok(main, "expected a primary TUI request");
    const system = JSON.stringify(main.messages.filter(m => m.role === "system"));
    assert.equal(system.split("Terminal: Rex.").length, 2);
    assert.match(system, /shared daemon.*another pane/);
    assert.doesNotMatch(system, /Terminal: Herdr|server-only/);
    console.log("OpenCode shared server used the Rex client environment");
  } finally {
    service.kill();
    if (service.exitCode === null && !service.signalCode) await once(service, "exit");
  }
}

async function installFixtures(endpoint) {
  await promisify(execFile)(fileURLToPath(new URL("../install.sh", import.meta.url)), [], { env });
  const config = join(home, ".config/opencode");
  const pi = join(home, ".pi/agent");
  await mkdir(join(home, ".config/agent-hooks"), { recursive: true });
  await writeFile(join(home, ".config/agent-hooks/host.md"), `${hostMarker}\n`);
  await writeFile(join(config, "opencode.json"), JSON.stringify({
    update: "disable", model: "fixture/test",
    providers: { fixture: {
      package: "@opencode/ai/providers/openai-compatible",
      settings: { baseURL: endpoint, apiKey: "fixture" }, models: { test: {} },
    } },
  }));
  await writeFile(join(pi, "models.json"), JSON.stringify({
    providers: { fixture: {
      api: "openai-completions", baseUrl: endpoint, apiKey: "fixture", models: [{ id: "test" }],
    } },
  }));
}

async function reply(request, response) {
  let body = "";
  for await (const data of request.setEncoding("utf8")) body += data;
  if (request.url.startsWith("/v1/messages") || request.url === "/v1/responses") {
    requests.push(body);
    return response.writeHead(400).end();
  }
  if (request.url !== "/v1/chat/completions") return response.writeHead(404).end();
  requests.push(body);
  response.writeHead(200, { "content-type": "text/event-stream" });
  const chunk = { id: "fixture", object: "chat.completion.chunk", model: "test", created: 0 };
  const delta = { role: "assistant", content: "Hello" };
  for (const choice of [{ delta, finish_reason: null }, { delta: {}, finish_reason: "stop" }]) {
    response.write(`data: ${JSON.stringify({ ...chunk, choices: [{ index: 0, ...choice }] })}\n\n`);
  }
  response.end("data: [DONE]\n\n");
}
