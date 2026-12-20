import { Rpc } from "@opencode/plugin/rpc";

export const signals = ["HC_TERMINAL_ID", "HERDR_ENV", "REX_BLOCK", "REX_SERVER", "KITTY_WINDOW_ID", "TMUX", "TMUX_PANE"];

export const terminal = Rpc.define({
  id: "agent-hooks.terminal",
  methods: {
    identify: {
      input: {
        type: "object",
        properties: {
          sessionID: { type: "string" },
          program: { type: "string" },
          present: { type: "array", items: { type: "string", enum: signals } },
        },
        required: ["sessionID", "program", "present"],
        additionalProperties: false,
      },
      output: { type: "boolean" },
    },
  },
  events: {},
});
