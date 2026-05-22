# claude-statusline

A bash statusline formatter for [Claude Code](https://claude.ai/code) that displays real-time API usage, model info, git context, and rate-limit countdowns directly in your terminal.

![Statusline showing model, effort, branch, and usage bars](screenshot.png)

Three color states are used to indicate usage level:
![Three color states: orange, green, red](screenshot_orange_green_red.png)

---

## What It Shows

Each segment is only rendered when data is available:

| Segment | Description |
|---|---|
| `model` | Current model name (e.g. `Sonnet 4.6`, `opus-4.7`) |
| `effort` | Effort level (e.g. `medium`) |
| `⎇ branch` | Git branch of the active workspace |
| `5h` | 5-hour rate limit — progress bar, percentage, and countdown to reset |
| `7d` | 7-day rate limit — progress bar, percentage, and countdown to reset |
| `ctx` | Context window usage — progress bar and percentage |

Progress bars use color to indicate usage level:

- **Green** — 0–69%
- **Orange** — 70–84%
- **Red** — 85–100%

Countdowns are formatted compactly: `4d 6h`, `2h13m`, `47m`, or `now`.

---

## Requirements

- Bash
- [`jq`](https://stedolan.github.io/jq/) for JSON parsing
- A terminal with 256-color support

---

## Setup

1. **Make the script executable:**
   ```bash
   cp statusline-command.sh ~/.claude/statusline-command.sh
   chmod +x statusline-command.sh
   ```

2. **Configure Claude Code** to use it as your status command by adding the following to your `settings.json` (or `~/.claude/settings.json` for a global setup):
   ```json
   {
     "statusLine": {
       "type": "command",
       "command": "sh ~/.claude/statusline-command.sh"
     }
   }
   ```

   Claude Code will pipe a JSON object describing the current session to the script's stdin. The script prints ANSI-formatted text to stdout, which Claude Code then displays as the statusline.

---

## Customization

All customization is done by editing `statusline-command.sh` directly.

### Colors

Edit the color palette at lines 6–14. All values are [256-color ANSI codes](https://en.wikipedia.org/wiki/ANSI_escape_code#8-bit):

```bash
label='\033[38;5;110m'        # dim cyan — "model:", "5h:", etc.
value='\033[38;5;255m'        # bright white — values
branch_col='\033[38;5;213m'   # magenta — git branch
sep_col='\033[38;5;240m'      # grey — separators and colons
mute='\033[38;5;244m'         # muted grey — reset countdown
```

Usage-level colors (green / orange / red) are defined in the `color_for_pct()` function at line 16.

### Bar width

Change `width=11` on line 27 to make progress bars wider or narrower:

```bash
local width=11   # number of block characters per bar
```

### Time format

The `fmt_remaining()` function (lines 38–48) controls how countdown times are displayed. Modify the `printf` calls there to change the format.

### Hide a segment

Comment out or delete the corresponding `parts+=()` line to remove a segment from the output:

- `model` — line 73
- `effort` — line 77
- `⎇ branch` — line 84
- `5h` rate limit — lines 89–103
- `7d` rate limit — lines 107–121
- `ctx` window — lines 125–130

### Separator character

The `·` dot between segments is on line 136. Replace it with any character you prefer.
