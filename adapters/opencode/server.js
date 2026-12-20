import { Plugin } from "@opencode/plugin";
import { execFile } from "node:child_process";
import { realpathSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { promisify } from "node:util";

import { signals, terminal } from "./rpc.js";

export default Plugin.define({
  id: "agent-hooks",
  async setup(context) {
    const sessions = new Map();
    const standalone = process.argv.includes("--stdio");
    const registration = await context.rpc.register(terminal, {
      async identify({ sessionID, program, present }) {
        if (standalone) return true;
        // A server may have inherited a different client's terminal.
        const env = { ...process.env, TERM_PROGRAM: /^[\w. -]{1,64}$/.test(program) ? program : "" };
        for (const key of signals) env[key] = present.includes(key) ? "1" : "";
        sessions.set(sessionID, sessionStart(env));
        return true;
      },
    });
    await context.session.hook("context", async (event) => {
      if (!sessions.has(event.sessionID)) {
        const env = standalone ? process.env : { ...process.env, AGENT_HOOKS_SHARED_SERVER: "1" };
        sessions.set(event.sessionID, sessionStart(env));
      }
      const text = await sessions.get(event.sessionID);
      if (text && !event.system.some(block => block.type === "text" && block.text === text)) {
        event.system.push({ type: "text", text });
      }
    });
    return () => registration.dispose();
  },
});

async function sessionStart(env) {
  try {
    const directory = dirname(realpathSync(new URL(import.meta.url)));
    const runner = resolve(directory, "../../bin/agent-hooks");
    const { stdout } = await promisify(execFile)(runner, ["run", "session-start"], { timeout: 5000, env });
    return stdout.trim();
  } catch (error) {
    console.error("agent-hooks:", error.message);
    return "";
  }
}
