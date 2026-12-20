import { realpathSync } from "node:fs";
import { dirname, resolve } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function agentHooks(pi: ExtensionAPI) {
  let context = "";
  pi.on("session_start", async () => {
    context = "";
    try {
      const directory = dirname(realpathSync(new URL(import.meta.url)));
      const runner = resolve(directory, "../bin/agent-hooks");
      const result = await pi.exec(runner, ["run", "session-start"], { timeout: 5000 });
      if (result.code === 0) context = result.stdout.trim();
      else console.error("agent-hooks:", result.stderr);
    } catch (error) {
      console.error("agent-hooks:", error);
    }
  });

  pi.on("before_agent_start", async event => {
    if (context) return { systemPrompt: event.systemPrompt + "\n\n" + context };
  });
}
