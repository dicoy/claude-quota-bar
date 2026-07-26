# osomtech Claude Code plugins

This repo is the `osomtech` marketplace: a collection of Claude Code
plugins, each living in its own directory under `plugins/`. Add the
marketplace once, then install any plugin from it:

```
/plugin marketplace add dicoy/osomtech
/plugin install <plugin-name>@osomtech
```

## quota-bar

A Claude Code status line showing how much of your 5-hour and 7-day usage
quota is left, with a countdown to the next reset. Requires a Claude.ai
Pro or Max subscription (the rate limit data isn't available otherwise).

![quota-bar status line showing 5h 56% and 7d 10% used, resetting in 0h7m](plugins/quota-bar/assets/screenshot.png)

```
[▀▀▀░░░░░░░] 5h 30% · 7d 17% (resets 3h12m)
```

Each cell is a half-block character: its foreground paints the 5-hour bar,
its background paints the 7-day bar, so both render at full resolution in
one line. Colors turn yellow at 50% used and red at 80%, independently per
window.

By default both windows show. To show only one, add `--show=five` or
`--show=seven` to the `command` in `settings.json`:

```
5h [███░░░░░░░] 30% (resets 3h12m)
```

### Install

```
/plugin install quota-bar@osomtech
```

On first session start after install, Claude Code will offer to wire it up
for you — a plugin can't register the main status line itself (only one
`statusLine` command can be active at a time, configured in
`~/.claude/settings.json`), so Claude reads your current config and, after
confirming with you, adds the entry itself. If you'd rather do it by hand,
see below.

### Manual setup

Add to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "<plugin-root>/scripts/quota-statusline.sh",
    "refreshInterval": 30
  }
}
```

Replace `<plugin-root>` with this plugin's installed path (shown in the
reminder message, or via `claude plugin details quota-bar`).

### Requirements

- `jq`
