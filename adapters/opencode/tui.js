import { Plugin } from "@opencode/plugin/tui";
import { signals, terminal } from "./rpc.js";

export default Plugin.define({
  id: "agent-hooks.terminal",
  setup(context) {
    const program = process.env.TERM_PROGRAM || "";
    const present = signals.filter(key =>
      key === "HERDR_ENV" ? process.env[key] === "1" : Boolean(process.env[key])
    );
    return context.ui.slot({
      append: "session.composer.top",
      render({ sessionID }) {
        // Without a location, RPC defaults to the server's home directory.
        const location = { directory: context.location?.directory };
        context.client.rpc(terminal).identify({ sessionID, program, present }, { location })
          .catch(error => console.error("agent-hooks:", error.message));
        return null;
      },
    });
  },
});
