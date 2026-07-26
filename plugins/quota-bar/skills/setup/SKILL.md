---
name: setup
description: Wire the quota-bar status line into the user's Claude Code settings
disable-model-invocation: true
---

Wire this plugin's status line script into the user's Claude Code config.

The script lives at `${CLAUDE_PLUGIN_ROOT}/scripts/quota-statusline.sh`.

1. Ask the user which windows they want to see: 5-hour only, 7-day only, or both (default). This maps to a `--show=` flag on the command: `--show=five`, `--show=seven`, or omit it entirely for both.
2. Read `~/.claude/settings.json` (create it with `{}` if it doesn't exist).
3. Look at the existing top-level `statusLine` field, if any:
   - **Absent**: propose adding
     ```json
     "statusLine": {
       "type": "command",
       "command": "${CLAUDE_PLUGIN_ROOT}/scripts/quota-statusline.sh",
       "refreshInterval": 30
     }
     ```
     (use the real resolved path in place of the placeholder, and the flag matching their answer from step 1 — omit `--show=...` entirely if they want both), briefly explain what it does, and apply it after the user confirms.
   - **Already points at this script**: tell the user it's already configured. If they asked to change which window(s) show, update just the `--show=` flag in the existing command string.
   - **Set to something else**: show the current value and the proposed one, and ask whether to replace it or leave it alone. Only one `statusLine` command can be active at a time, so don't overwrite silently.
4. Preserve every other key already in `settings.json` — only touch the `statusLine` field.
5. After editing, tell the user:
   - `jq` must be installed for the script to work.
   - The bar only renders data for Claude.ai Pro/Max subscribers, and only after the first API response in a session (that's when `rate_limits` first appears).
   - The change takes effect on the next session start.
   - To get future updates, run `/plugin marketplace update osomtech`.

Treat this like any other edit to the user's global config: show what's changing and get their go-ahead before writing, per standard practice for editing shared/config files.
