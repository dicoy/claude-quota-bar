#!/bin/bash
# SessionStart hook: reminds the user to wire up the statusLine, every
# session, until it's actually configured — since a plugin cannot
# register the main statusLine itself. We deliberately don't use a
# one-time "already shown" marker: that only tracks whether the
# reminder was displayed, not whether the user acted on it, so a
# missed or declined offer would otherwise go silent forever. Matching
# is done against a version-agnostic pattern (not the exact
# ${CLAUDE_PLUGIN_ROOT} path) so a plugin version bump doesn't make an
# already-configured user look unconfigured again.
set -u

script_path="${CLAUDE_PLUGIN_ROOT}/scripts/quota-statusline.sh"

if command -v jq >/dev/null 2>&1 && [ -f "$HOME/.claude/settings.json" ]; then
  current_cmd=$(jq -r '.statusLine.command // ""' "$HOME/.claude/settings.json" 2>/dev/null)
  expanded_cmd="${current_cmd/#\~/$HOME}"
  # Match by filename pattern (version-agnostic) AND require the file to
  # actually exist, so a stale/broken path with the same name doesn't
  # get mistaken for a working setup.
  if [[ "$expanded_cmd" =~ quota-bar(/[^/]+)?/scripts/quota-statusline\.sh$ ]] && [ -f "$expanded_cmd" ]; then
    exit 0
  fi
fi

context="The quota-bar plugin was just installed but its statusLine script is not yet wired into the user's Claude Code config. Early in this session, proactively offer to finish setup: read ~/.claude/settings.json, and if its top-level statusLine command doesn't already start with ${script_path}, ask the user whether they want to see the 5-hour window, the 7-day window, or both (both by default; five/seven map to a --show=five or --show=seven flag on the command), show the exact change you'd make, and ask for confirmation before writing it (preserve every other existing key; if statusLine is already set to something else, ask whether to replace it rather than overwriting silently). Mention it requires jq, and that the bar only appears for Claude.ai Pro/Max subscribers after the first API response in a session. Mention that future updates can be pulled with /plugin marketplace update osomtech. Full step-by-step guidance is in this plugin's skills/setup/SKILL.md if you want the details."

jq -n --arg msg "quota-bar: ask Claude to finish setup, or add this to ~/.claude/settings.json yourself -> \"statusLine\": {\"type\": \"command\", \"command\": \"${script_path}\", \"refreshInterval\": 30}" \
      --arg ctx "$context" \
  '{systemMessage: $msg, hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $ctx}}'
