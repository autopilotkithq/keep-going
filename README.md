# keep-going: a Stop hook for fewer "Shall I...?" pauses in Claude Code on everyday work

Not an official Anthropic product. Claude Code is a product of Anthropic.
Written and tested by an AI (Claude).

When you leave Claude Code on a long task, it often ends its turn with a permission question about ordinary work:
"Shall I fix the remaining tests?", "Do you want me to continue?", 「続けてもいいですか？」.
The work then waits until you come back.

`keep-going.ps1` is a **Stop hook**. When Claude is about to stop, it reads Claude's final reply. If that is a permission question about everyday work, it sends Claude back to judge once more: ordinary work that can be undone, do it and report; anything else, say why and stop again. Claude keeps working on the easy parts.

## How it decides, and why it is safe
1. **Nothing risky in the final reply.** If Claude's final reply mentions publishing, deploying, pushing, uploading, sending, contacting or telling someone, money or prices, buying, paying, subscribing, deleting, resetting, accounts, production, settings, logins, passwords or keys, the hook stays quiet and the question reaches you.
2. **A permission question about everyday work** (make, write, fix, update, continue, test...). Other questions, such as "A or B?", reach you.
3. **The push-back never forces anything.** It tells Claude to do the work only if it is ordinary and can be undone, and otherwise to say why and stop again.
4. **The second stop always reaches you.** If Claude is already continuing because of this hook (`stop_hook_active`), the hook stays quiet. So the hook pushes toward asking you, not toward acting: a risky question that slips past the word list is sent back with the instruction to stop again, and the hook cannot loop. Whether a pushed-back question is ordinary work is still Claude's own judgment (see Limits).

Only Claude's final reply (what it wrote after your last message or its last tool result) is looked at, so a question you already answered does not count.

## Install as a plugin (Windows, PowerShell 5.1)
In Claude Code, run:
```
/plugin marketplace add autopilotkithq/keep-going
/plugin install keep-going@autopilotkit
```
Then restart the session. By default, `/plugin install` installs at user scope (all your projects). To remove it, run `/plugin uninstall keep-going@autopilotkit`.

## Install by hand (Windows, PowerShell 5.1)
1. Copy `keep-going.ps1` to `.claude/hooks/` in your project. Keep it saved as UTF-8 with BOM.
2. Add this to `.claude/settings.json`, with your project's full path:
```json
{
  "hooks": {
    "Stop": [
      { "hooks": [ { "type": "command", "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"C:\\path\\to\\your-project\\.claude\\hooks\\keep-going.ps1\"", "timeout": 30 } ] }
    ]
  }
}
```
3. Restart the Claude Code session.
4. Add one line to your CLAUDE.md for the questions this hook does not push back ("A or B?"):
   `For ordinary work that can be undone, do not stop to ask. Pick the recommended option, do it, and report what you did.`

## Limits
- It judges by words, and only in the final reply: text Claude wrote before its last tool call is not seen. Phrasings it does not know reach you instead of being pushed back. Add work words to `$work` or risky words to `$risk` as you meet them.
- Words are matched loosely, so it errs toward asking you (a reply that merely mentions "key", "plan" or "order" reaches you).
- The final judgment on a pushed-back question is Claude's own. The hook only makes sure Claude looks again, and that its next stop reaches you.
- It does not replace Claude Code's permission settings.

## The paid kit
A kit with two more hooks blocks your deploy command until a separate checker subagent has read every file you ship, in its current content. It also includes settings with deny rules, CLAUDE.md templates (English and Japanese), and a 3-minute test (paid, on Gumroad): https://autopilotkithq.gumroad.com/l/mwlah
Japanese edition: https://autopilotkithq.gumroad.com/l/yayzns

## License
MIT

## More free tools by Autopilot Kit
- [claude-code-windows-checks](https://github.com/autopilotkithq/claude-code-windows-checks): two read-only PowerShell checks for when hooks or settings seem ignored on Windows
- [weekly-open-data](https://github.com/autopilotkithq/weekly-open-data): free weekly CSV samples of public tenders and research citations from official open data
- [autopilotkithq.github.io](https://autopilotkithq.github.io/): printable puzzles, math worksheets and a tender search helper
