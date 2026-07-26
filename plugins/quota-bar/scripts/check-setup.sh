#!/bin/bash
# SessionStart hook: reminds the user once to wire up the statusLine,
# since a plugin cannot register the main statusLine itself.
set -u

marker="${CLAUDE_PLUGIN_DATA}/setup-reminder-shown"
[ -f "$marker" ] && exit 0

mkdir -p "${CLAUDE_PLUGIN_DATA}"
touch "$marker"

script_path="${CLAUDE_PLUGIN_ROOT}/scripts/quota-statusline.sh"

if command -v jq >/dev/null 2>&1 && [ -f "$HOME/.claude/settings.json" ] && \
   jq -e --arg p "$script_path" '(.statusLine.command // "") | startswith($p)' "$HOME/.claude/settings.json" >/dev/null 2>&1; then
  exit 0
fi

context="The quota-bar plugin was just installed but its statusLine script is not yet wired into the user's Claude Code config. Early in this session, proactively offer to finish setup: read ~/.claude/settings.json, and if its top-level statusLine command doesn't already start with ${script_path}, ask the user whether they want to see the 5-hour window, the 7-day window, or both (both by default; five/seven map to a --show=five or --show=seven flag on the command), show the exact change you'd make, and ask for confirmation before writing it (preserve every other existing key; if statusLine is already set to something else, ask whether to replace it rather than overwriting silently). Mention it requires jq, and that the bar only appears for Claude.ai Pro/Max subscribers after the first API response in a session. Mention that future updates can be pulled with /plugin marketplace update osomtech. Full step-by-step guidance is in this plugin's skills/setup/SKILL.md if you want the details."

jq -n --arg msg "quota-bar: ask Claude to finish setup, or add this to ~/.claude/settings.json yourself -> \"statusLine\": {\"type\": \"command\", \"command\": \"${script_path}\", \"refreshInterval\": 30}" \
      --arg ctx "$context" \
  '{systemMessage: $msg, additionalContext: $ctx}'
