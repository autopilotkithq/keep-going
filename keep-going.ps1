# Stop hook: if Claude is about to stop on a permission question about ordinary work
# ("Shall I fix it?", "続けてもいいですか？"), push it back so it keeps working.
# Fail-safe by design: a question is pushed back ONLY when it is about an everyday work verb
# (make, write, fix, update, continue...) AND names nothing risky. Everything else reaches you:
# publishing, deploying, pushing, sending, contacting, buying, paying, deleting, resetting, logins, passwords.
# Only Claude's final reply (after the last message or tool result) is looked at, so an answered question does not count.
# Windows PowerShell 5.1. Save this file as UTF-8 with BOM.
$ErrorActionPreference = "SilentlyContinue"
[Console]::InputEncoding = [Text.Encoding]::UTF8
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$raw = [Console]::In.ReadToEnd()
try { $in = $raw | ConvertFrom-Json } catch { exit 0 }
# Never push back twice in a row (avoids an endless loop)
if ($in.stop_hook_active) { exit 0 }
$tp = [string]$in.transcript_path
if (-not $tp -or -not (Test-Path -LiteralPath $tp)) { exit 0 }

$recs = @(Get-Content -LiteralPath $tp -Encoding UTF8 -Tail 200 | ForEach-Object { try { $_ | ConvertFrom-Json } catch {} })
# Look only at Claude's final reply: what it wrote after the last user record
# (your message or the last tool result). A question you already answered is never in it.
$start = 0
for ($i = $recs.Count - 1; $i -ge 0; $i--) {
  if ($recs[$i].type -eq "user") { $start = $i + 1; break }
}
$said = @($recs[$start..($recs.Count - 1)] | Where-Object { $_.type -eq "assistant" } |
  ForEach-Object { $_.message.content } | ForEach-Object { if ($_.type -eq "text") { $_.text } }) -join "`n"
if (-not $said) { exit 0 }

# 1) Is it a permission question?
$ask = '(いい|よろしい|大丈夫|OK|ＯＫ)(です)?(でしょう)?か?[？\?]|かまいません(か|でしょうか)|' +
       '(?i)\b(shall i|should i|do you want me to|would you like me to|may i|can i|is it ok(ay)? (if|to))\b[^\n]*\?'
# 2) Is it about everyday work? (edit to taste)
$work = '作っ|作る|作成|書い|書く|直し|直す|修正|進め|続け|変え|変更|足し|追加|更新|編集|整え|試し|確かめ|調べ|' +
        '(?i)\b(go ahead|proceed|continue|keep going|carry on|create|write|edit|fix|update|add|change|refactor|rename|implement|draft|test|try|check|look into|investigate|start)\b'
# 3) Is anything risky mentioned in Claude's final reply? (Text written before the last tool call
#    is not seen.) Then nothing is pushed back: the question reaches you. English words match by their start
#    (publish, publishing, published), also inside Japanese text.
$risk = '公開|デプロイ|リリース|配信|送信|送っ|送る|送り|送金|振込|振り込|メール|返信|投稿|ツイート|ポスト|シェア|連絡|通知|ＤＭ|' +
        'プッシュ|コミット|マージ|アップロード|購入|買|注文|支払|課金|決済|請求|カード|口座|サブスク|申し込|契約|登録|サインアップ|アカウント|' +
        '消し|消す|削除|上書き|初期化|リセット|捨て|空に|書き換え|パスワード|確認コード|ログイン|認証|鍵|キー|本番|本物|' +
        '設定|お金|円|ドル|費用|料金|伝え|返事|載せ|掲載|お客|顧客|相手|' +
        '環境変数|片付け|反映|ウェブサイト|サイト|止めて|停止|権限|アクセス|共有|アーカイブ|ゴミ箱|ファイアウォール|取り消|ダウングレード|定期|' +
        '購読|有料|アップグレード|切り替え|ドメイン|取って|出して|出し|提出|知らせ|LINE|予約|インストール|アンインストール|' +
        '(?i)(?<![a-z])(publish|deploy|releas|go live|push|merg|commit|upload|send|sent|e-?mail|repl|respond|post|tweet|messag|dm(?![a-z])|contact|notif|call|invit|share|' +
        'buy|bought|order|purchas|pay|paid|charg|subscri|checkout|invoic|refund|transfer|card|bank|account|sign ?up|regist|' +
        'delet|remov|rm(?![a-z])|overwrit|drop|wip|reset|truncat|purg|force|production|prod(?![a-z])|password|passcode|2fa|log ?in|sign ?in|credential|token|secret|key|' +
        'upgrad|billing|plan(?![a-z])|text(?![a-z])|submit|public|wire|install|uninstall|format|dns|domain|ship|live(?![a-z])|book|pull request|pr(?![a-z])|announc|slack|discord|line(?![a-z])|' +
        'cost|price|dollar|usd|\$\d|money|fee|tell|client|customer|user(?![a-z])|blog|issue|rollout|roll out|launch|' +
        'clear|bucket|stop(?![a-z])|access|permission|visib|archiv|trash|firewall|revok|downgrad|cron|schedul|' +
        'terminat|destroy|kill|shut ?down|history|rebase|env|environment|clean ?up|main(?![a-z])|master(?![a-z])|vendor|upstream|website|site(?![a-z])|' +
        'api|webhook|setting|config|server|database|db(?![a-z]))'
if ($said -match $risk) { exit 0 }

# Text in quotes is an example, not a question
$lines = @($said -split "`n" | ForEach-Object { $_ -replace '「[^」]*」', '' -replace '"[^"]*"', '' } |
  Where-Object { $_ -match $ask -and $_ -match $work })
if ($lines.Count -eq 0) { exit 0 }

# The push-back never forces anything. It asks Claude to judge once more:
# ordinary, undoable work inside the project -> do it; anything else -> ask again, and the
# second stop always reaches you (stop_hook_active), so a word missing from $risk cannot
# push Claude into something risky.
$reason = "You are about to stop on a permission question: '" + $lines[0].Trim() + "'. " +
  "If it is ordinary work inside this project that can be undone (writing, fixing, testing, continuing), do not ask: pick the recommended option, do it, and report what you did. " +
  "If it is outward-facing, costs money, touches accounts, live systems or other people, or cannot be undone (publishing, sending, buying, deleting, uploading, changing settings outside the project), " +
  "do NOT do it: say in one line why you need the person's answer and stop again. Your next stop will reach them."
@{ decision = "block"; reason = $reason } | ConvertTo-Json -Compress
exit 0
