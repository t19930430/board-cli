# board CLI — five standalone apps for Muse

**Muse is brilliant at understanding you — and terrible at remembering
exactly.** It forgets what eggs cost last week, which promises you made,
and whether the total on a receipt actually adds up. board CLI is the
other half: local ledgers that never forget, never round, and check every
number, while Muse does the talking, reading, and judging.

It ships as **five standalone apps in one install**. Each has its own
name, color, icon, ledger, and screen — use one, or use all five. There
is no shared dashboard to learn and no account to create: each app stands
on its own, and its screen is a single self-contained HTML file you can
open, keep, or share as-is. Your data stays in local JSON ledgers on your
machine. No accounts, no bank logins, no cloud.

| App | Command | What it does for you |
| --- | --- | --- |
| 🧾 **Price Book** | `board receipt` | Snap receipts; know the cheapest store for everything you rebuy, and get flagged the week a price jumps. |
| 🎙 **Promise Notes** | `board voice` | Speak; every promise and deadline is kept, searchable, and surfaced before it goes stale. |
| 🗓 **Who's In?** | `board meet` | Organizing without the chase: see who hasn't replied, send the nudge, decide with reasons. |
| 💧 **Leak Check** | `board leak` | Forgotten subscriptions, quiet hikes, double charges — annualized into one number: what leaks per year. |
| 👁 **Change Watch** | `board watch` | Only the URLs you choose, checked only when you ask; only meaningful changes are reported. |

**Museは理解が上手で、正確な記憶が苦手です。** 先週の卵の値段も、
自分がした約束も、レシートの合計が合っているかも、覚えていません。
board CLIはその相方です。忘れず、丸めず、全ての数字を照合する
ローカル台帳をCLIが持ち、会話・読み取り・判断はClaudeが担います。

中身は**独立した5つのアプリ**です。それぞれ名前・色・アイコン・台帳・
画面が別で、1つだけでも全部でも使えます。共通ダッシュボードの使い方を
覚える必要はなく、アカウント登録もありません。各アプリの画面は
単体で完結するHTMLファイル1枚で、そのまま開く・保存する・渡すができます。
データは手元のJSON台帳だけ。銀行ログインもクラウドも不要です。

| アプリ | コマンド | できること |
| --- | --- | --- |
| 🧾 **底値帳** | `board receipt` | レシートを撮るだけで、店ごとの底値が残り、値上げした週に気づける |
| 🎙 **約束メモ** | `board voice` | 話すだけで、約束と期限が残り、放置される前に出てくる |
| 🗓 **幹事ノート** | `board meet` | 誰から返事が来ていないか名指しで分かり、催促文と確定判定まで |
| 💧 **漏れチェック** | `board leak` | サブスク・値上げ・二重払いを年間換算し、「年いくら漏れているか」が分かる |
| 👁 **変化ウォッチ** | `board watch` | 登録したURLだけ、確認したときだけ見て、意味のある変化だけ知らせる |

## Install & your first 30 seconds / インストールと最初の30秒

1. **Install:** paste this repository's GitHub link into Muse and say
   **"install it"**. Muse fetches the binary and wires it up as a skill.
   One install brings all five apps; you only ever open the ones you use.
2. **Check it worked:** ask Muse to run `board --version`. You should see
   something like `board-cli 0.10.0`. Then `board --help` — the top lists
   the five apps. If either fails, tell Muse "boardが動くか確認して /
   check that board runs" and let it fix the wiring; you never need to
   build anything yourself.
3. **Pick one app and start there.** Organizing something? `board meet`.
   Curious what leaks? `board leak` — even with empty ledgers it tells
   you what to import first instead of just showing zeros. Shopping?
   Hand Muse a receipt photo (phrases below).
4. **See an app's screen:** each app generates its own standalone screen.
   Generate just the one you use and open it — it is complete by itself,
   with its own name, color, and icon:

```sh
./board receipt view receipt.html   # Price Book / 底値帳
./board voice view voice.html       # Promise Notes / 約束メモ
./board meet view meet.html         # Who's In? / 幹事ノート
./board leak view leak.html         # Leak Check / 漏れチェック
./board watch view watch.html  # standalone Change Watch screen       # Change Watch / 変化ウォッチ
```

インストール: GitHubリンクをClaudeに貼って「install it」と言うだけです。
1回のインストールで5アプリ全部が入り、使うものだけ開けば大丈夫です。
成功確認は `board --version`（`board-cli 0.10.0` のように出ればOK）と
`board --help`（冒頭に5アプリが並びます）。
最初は1つ選んで始めてください。日程調整なら `board meet`、
漏れが気になるなら `board leak`（台帳が空でも次に取り込むものを案内します）、
買い物ならレシート写真をClaudeに渡すところから。
画面はアプリごとに単体で生成でき、それぞれ名前・色・アイコンを持った
完結した1枚として開けます。

## Say this to Muse / Museにこう言え

You never write JSON by hand. Muse reads and converts; the CLI checks the
numbers and keeps the ledger. Copy-paste phrases that work, per app:

JSONを手書きする必要はありません。読み取りと変換はClaude、照合と記録はCLI
の分担です。アプリごとに、そのまま使える定型文:

| App | Say this (English) | こう言え（日本語） |
| --- | --- | --- |
| 🧾 Price Book / 底値帳 | "Read this receipt photo, turn it into board receipt JSON, and import it. If the items don't add up to the total, show me the difference — don't fix it silently." | 「このレシート写真をboard receipt用のJSONにして取り込んで。品目合計と合計が合わない場合は差額を教えて、勝手に直さないで」 |
| 🎙 Promise Notes / 約束メモ | "Transcribe this voice note, pull out every promise and deadline, and import it into board voice. Then show me `board voice todos`." | 「この音声を文字起こしして、約束と期限を全部抽出してboard voiceに取り込んで。そのあと未完了の約束を見せて」 |
| 🗓 Who's In? / 幹事ノート | "Convert these chat replies into board meet answers (yes/maybe/no per candidate) and record them. Leave anyone ambiguous as pending and tell me who they are." | 「このLINEの返信をboard meetの回答（候補ごとに○△×）に変換して記録して。曖昧な人は保留のままにして、誰か教えて」 |
| 💧 Leak Check / 漏れチェック | "Run `board leak` and tell me the yearly total first, then the biggest leaks in order with what to do about each." | 「board leakで年間の漏れ総額を先に出して、大きい順に次にやることと一緒に教えて」 |
| 👁 Change Watch / 変化ウォッチ | "Register this URL in board watch and check it once now so the baseline is saved. Tell me only the meaningful changes." | 「このURLをboard watchに登録して、基準保存のために今1回checkして。意味のある変化だけ教えて」 |
| 🚚 Favorite Spots / お気に入り店 | "Register this Instagram food truck in board spot. Every morning, get my current location into `board spot location set`, check the accounts from `board spot due-check` on Instagram (posts with images and captions included), import their opening info with place coordinates, refresh nearby picks via `board spot nearby prompt`, and show me the `board spot view` screen with this week's openings, Instagram posts, and nearby picks with Google Maps links and distances from where I am." | "「このInstagramのキッチンカーをboard spotに登録して。毎朝、現在地をboard spot location setに入れて、board spot due-check の店をInstagramで確認して投稿（画像・キャプション要約）と出店情報を場所の座標つきで取り込み、board spot nearby promptで近隣おすすめも更新して、今週の出店・Instagram投稿・近くの良いお店を現在地からの距離とGoogle Mapリンクつきで画面（board spot view）で見せて」" |
| Periodic checks / 定期確認 | "Every morning, run `board watch check`, `board meet pending`, and `board voice todos`, and only message me if something changed, someone is still silent near a deadline, or a promise is overdue." | 「毎朝、board watch check と board meet pending と board voice todos を確認して、変化があった時・期限が近いのに未回答の人がいる時・期限超過の約束がある時だけ教えて」 |

---

## 🧾 Price Book / 底値帳 (`board receipt`) — a standalone app

**Just snap the receipt.** Muse reads the photo and structures the items;
the CLI refuses any receipt whose items don't add up to the printed total
(so a misread digit can never quietly poison your records), then builds
your personal price book from what you *actually* paid.

Before: "Eggs feel expensive lately." After, from three sample receipts:

```text
$ board receipt cheapest たまご
「たまご」の底値（店別・最安順）
  ドラッグB ★最安: 最安 ¥258（2026-12-12・卵 M 10玉・1個あたり¥25）／直近 ¥258
  スーパーA: 最安 ¥298（2026-12-10・卵 M 10玉・1個あたり¥29）／直近 ¥318（2026-12-17）
  → ドラッグBで買うと、いちばん高い直近価格より1回あたり¥60安い
```

¥60 a week on eggs alone is about ¥3,100 a year — and eggs are one line
item. The ledger finds the same gap for milk, detergent, and everything
else you buy on repeat, and flags it the week a store quietly raises a
price 20%+ (`board receipt alerts`) instead of you noticing months later.

```sh
# Hand Muse a receipt photo; it writes receipts.json like:
# {"store":"スーパーA","date":"2026-12-10","total":796,
#  "items":[{"name":"卵 M 10玉","price":298,"category":"食品"}]}
./board receipt import receipts.json        # files, several at once, or - for stdin
./board receipt cheapest たまご              # floor price by store (name variants merged)
./board receipt summary 2026-12             # month total vs last month, top items
./board receipt alerts                      # price hikes, unusual receipts, duplicates
./board receipt digest                      # last 7 days vs the 7 before
./board receipt view receipt.html           # standalone Price Book screen (searchable)
```

- Name variants are merged for you: たまご / 玉子 / 卵 / eggs are one item,
  full-width and spacing differences included. Per-piece prices are shown
  when the pack size is in the name (10玉 → ¥25 each).
- Quality gate: items − discount must equal the receipt total, or nothing
  is imported and the difference is shown. Re-imports never duplicate.
- Cash purchases included — the hole card statements can't see.
- Currencies: set `"currency":"USD"` on the receipt. Omit it and the
  amount stays JPY, so old ledgers do not change. `--currency USD` or
  `BOARD_CURRENCY` applies only when JSON has no currency. Precedence is
  JSON, then `--currency`, then `BOARD_CURRENCY`, then JPY. JPY/KRW are
  whole numbers (`258` → ¥258); USD/EUR/GBP and other codes are decimals
  stored as minor units (`2.98` → $2.98 or €2.98, `1234.56` → $1,234.56).
  An invalid code is an error and that import is not saved. List totals,
  cheapest, summary, alerts, and digest are grouped per currency and never
  added or compared across currencies.
- The ledger lives at `~/.board-receipt-ledger.json`
  (override with `BOARD_RECEIPT_LEDGER`). Output `--lang ja` / `--lang en`.

底値帳（`board receipt`）は単体で使えるアプリです。**撮るだけ**で、Museが品目を
構造化し、CLIが合計照合（合わないレシートは差額を示して拒否）・底値・
値上げ検知を持ちます。たまご/玉子/卵の表記ゆれは名寄せされ、
「どの店で買うと1回いくら安いか」が数字で出ます。現金払いも含むので、
カード明細では見えない支出まで残ります。通貨はJSONの`currency`です（無い場合はJPYなので、通貨の無い古い台帳はそのままです）。importの`--currency`と環境変数`BOARD_CURRENCY`は、JSONに通貨が無いときの既定です（優先順位: JSON、`--currency`、`BOARD_CURRENCY`、JPY）。JPY/KRWは整数（258 → ¥258）、USD/EUR/GBPなどは小数第2位（2.98 → $2.98、1234.56 → $1,234.56）で、内部は最小単位の整数です。不正な通貨コードはエラーになり、その取り込みは保存しません。list・底値・summary・alerts・digestの合計は通貨ごとに分かれ、異なる通貨を足したり比べたりしません。

## 🎙 Promise Notes / 約束メモ (`board voice`) — a standalone app

**Just speak.** The thought you have in the kitchen, the promise you make
on the phone, the idea in the shower — say it to Muse, and it lands in a
ledger that can answer "what did I promise last week?" months later.

Before: a voice note you never replay, a promise you half-remember.
After:

```text
$ board voice todos
[ ] ⚠期限超過 卵と牛乳を買う  (#1-1 2026-12-10 期限 2026-12-15)
[ ] ・7日以上放置 voice試作を作る  (#2-1 2026-12-10)
未完了: 2件

$ board voice weekly
# 週次振り返り 2026-12-12〜2026-12-18: 記録5件（前週2件）
- よく出たタグ: #家事×3 #仕事×2
- 約束: 未完了2件（期限超過1件・7日以上放置1件）／今週の記録で完了1件
```

A chat app remembers the conversation. This remembers the *commitments* —
with deadlines, staleness warnings, and a weekly review that shows what
you actually talked about, not what you meant to write down.

```sh
# Hand Muse a voice note. It can write structured JSON:
# {"date":"2026-12-16","title":"買い物メモ","text":"冷蔵庫の卵が残り2個…",
#  "tags":["家事"],"todos":[{"text":"卵と牛乳を買う","due":"2026-12-20"}]}
# …or you can skip JSON entirely and import the transcript as-is:
./board voice import notes.md               # text/Markdown/JSON/JSONL, several files, or -
./board voice search 卵 買い物               # AND search over text, titles, tags
./board voice todos                         # open promises, overdue & stale first
./board voice done 1 1                      # mark a promise done
./board voice weekly                        # 7-day review: entries, tags, promises
./board voice digest                        # today's digest (or digest YYYY-MM-DD)
./board voice view voice.html               # standalone Promise Notes screen (search + tag filters)
```

- Zero-format input: plain transcripts import directly; `- [ ]` lines
  become promises and `#tags` become tags automatically.
- Promises carry optional due dates; overdue and 7-day-stale ones are
  flagged before they become apologies.
- Re-importing the same text does not create duplicates.
- The ledger lives at `~/.board-voice-ledger.json`
  (override with `BOARD_VOICE_LEDGER`). Output `--lang ja` / `--lang en`.

約束メモ（`board voice`）は単体で使えるアプリです。**話すだけ**で、Museが文字起こし・
要約・約束抽出をして、CLIが台帳・全文検索・未完了の約束一覧・週次
振り返りを持ちます。期限超過と7日以上放置の約束は先に表示されるので、
「言ったのに忘れてた」が起きません。文字起こしテキストやMarkdownを
そのまま渡しても取り込めます（`- [ ]`行は約束、`#タグ`はタグ）。

## 🗓 Who's In? / 幹事ノート (`board meet`) — a standalone app

**Who hasn't replied yet?** That's the question that makes organizing
miserable — not counting votes, but chasing silence. board meet keeps
candidates, members, and yes/maybe/no replies in a ledger, names the
non-responders with deadline warnings, and drafts the nudge for you.

```sh
./board meet new --title "Year-end party" \
  --candidates "2026-12-20 19:00,2026-12-21 19:00" \
  --members "Tanaka,Sato*,Suzuki" --deadline 2026-12-19   # * = required
./board meet answer 1 Tanaka "yes,no"      # ○×△ / o,x,- / free text via Muse
./board meet import 1 poll.csv             # poll-site CSV or JSON
./board meet pending                       # who hasn't replied, deadline warnings
./board meet nudge 1                       # ready-to-paste reminder text
./board meet decide 1                      # best date, required vetoes applied, with reasons
./board meet confirm 1 2 && ./board meet announce 1   # confirmation message
./board meet ics 1 party.ics               # calendar file
./board meet view meet.html                # standalone Who's In? screen (searchable)
```

A date a required member said no to is excluded automatically, and
`decide` shows its reasoning (yes/maybe counts, vetoes, who is still
missing) instead of just a winner. The ledger lives at
`~/.board-meet-ledger.json` (override with `BOARD_MEET_LEDGER`).

幹事ノート（`board meet`）は単体で使えるアプリです。日程調整で一番つらい「誰から回答が来ていないか」を
名指しで表示し、催促文まで作ります。必須の人が×の日は自動で除外され、
確定判定は理由つき。調整さん風CSVの取り込み、確定連絡文、カレンダー用
.ics、画面HTMLまで一通りあります。

## 💧 Leak Check / 漏れチェック (`board leak`) — a standalone app

**How much is leaking per year, in actual money?** Forgotten
subscriptions, quiet price hikes on recurring charges, double charges,
and grocery items that crept up 20% — board leak cross-checks your card
ledger and receipt ledger and annualizes every leak it finds.

```sh
./board leak                # annual leakage total first, then the breakdown
./board leak subs           # subscriptions by yearly cost, next charge dates
./board leak hikes          # recurring-charge and receipt-item price hikes
./board leak dupes          # suspected double charges
./board leak view leak.html # standalone Leak Check screen
```

Every finding comes with a next action ("cancel or downgrade", "ask for
a refund"), and amounts are kept separate per currency. It reads the
`board card` and `board receipt` ledgers — import those first and leak
does the rest. No bank login, nothing leaves your machine.

漏れチェック（`board leak`）は単体で使えるアプリです。サブスク年額・定期課金の値上げ・二重払い
疑い・レシート品目の値上げを年間換算し、「年いくら漏れているか」を冒頭に
金額で示します。各項目に次にやることつき。カード台帳とレシート台帳を
取り込んでおくだけで、照合はCLIがやります。

## 👁 Change Watch / 変化ウォッチ (`board watch`) — a standalone app

**The CLI watches; Muse reads the meaning.** Prices, stock, terms,
deadlines, new posts — you can't check every day, but you want to know
when something changes. board watch compares the URLs *you* specify
against last time and reports only the meaningful difference.

```sh
./board watch add https://example.com/feed.xml --name "Example feed"
./board watch add https://example.com/price.json --json-path data.price
./board watch add https://example.com/news --keyword "release"
./board watch check          # meaningful diffs only; first run saves the baseline
./board watch history        # when did it change?
./board watch view watch.html  # standalone Change Watch screen
```

Feed entries, JSON value changes, and added/removed lines — normalized
so ads and timestamps don't cry wolf. Only your URLs, no crawling,
checks run when you ask. The ledger lives at
`~/.board-watch-ledger.json` (override with `BOARD_WATCH_LEDGER`).

変化ウォッチ（`board watch`）は単体で使えるアプリです。指定URLのRSS・JSON・ページを前回と比較し、
意味のある差分だけ報告します。キーワード絞り込みとJSONパス指定で見たい
部分だけ監視でき、変化履歴も残ります。自動巡回はせず、確認は明示実行のみ。

## 🚚 Favorite Spots / お気に入り店 (`board spot`) — Instagram food trucks & restaurants

**Register the Instagram accounts you love; Muse tells you where they
will be and which one to pick.** Kitchen cars post their schedule on
Instagram and nowhere else — this app keeps those posts as a ledger of
dates, places, and map pins, then ranks recommendations by how soon
they open, how far they are from home, your favorite rating, and how
long since you last went.

The CLI never accesses Instagram (no scraping, no login). Muse reads
posts through the official Instagram connector and imports them — no
transcription needed: `board spot collect` prints the exact auto-fetch
procedure with the due accounts, their known post URLs, and the fetch
start date filled in from the ledger, and `board spot import` accepts
the connector's raw output (`social_posts_v1`) directly, converting
post URL / date / caption opening mechanically (registered accounts
only; known posts are skipped so hand-written summaries survive).
Muse then reads only the new captions and adds opening info
(date / place / address / coordinates / hours) as a small events JSON
on the same post URLs. `board spot import --dry-run` validates without
saving. Place coordinates come from a Places lookup or a
Google Maps link you paste — unknown coordinates stay blank, never guessed.

Registration is evidence-gated: a spot only counts as verified (and
appears in events / recommendations / digest / due-check) when the
evidence set passes — evidence URL + type + name match + address match.
Registering without evidence leaves the spot **unverified and excluded**
from picks and schedule until it is verified. Evidence is recorded
(type, URL, date) so `board spot audit` can re-check it later; note the
name/address match is the registrant's attestation, and
official-website / listing evidence accepts any https host — the gate
checks the shape of the evidence, it does not prove a site is official.

```sh
# Verified registration needs the evidence set (without it: unverified, excluded)
./board spot add @truck.example --name 例キッチンカー --category kitchen-car --area 東京 --priority 5 \
    --evidence-type instagram-profile \
    --evidence-url https://www.instagram.com/truck.example/ --name-match --address-match
./board spot location set --lat 35.6812 --lng 139.7671 --label 現在地 --accuracy-m 32
                                      # current location (Muse reads the device
                                      # location and passes it; CLI never fetches it).
                                      # Distance base for nearby picks / events /
                                      # recommendations / view. `location clear` deletes.
./board spot nearby prompt            # prints the built-in nearby flow for Muse:
                                      # location -> Places -> nearby import -> list/view
./board spot nearby list --radius-km 3 --json   # nearby picks, distance from here
./board spot home --name 自宅 --lat 35.6812 --lng 139.7671   # fallback distance base
./board spot collect --json           # auto-fetch procedure + due accounts/known post URLs
./board spot import posts.json        # raw connector output or structured JSON (--dry-run = validate only)
./board spot events --days 7          # upcoming openings, distance + Google Maps link
./board spot recommend --days 7       # ranked picks with reasons
./board spot event revive @truck.example --date 2026-12-26 --place 東京駅前 --url <post URL>
                                      # the ONLY way to revive a cancelled opening
./board spot visited @truck.example --rating 5
./board spot digest --json            # periodic report: events + picks + due checks
./board spot due-check --json         # stale checks (envelope JSON, non-zero exit when attention needed)
./board spot audit --json             # full ledger audit (spots/candidates/nearby/events; non-zero exit on findings)
./board spot visits                   # visit history, newest first
./board spot schedule                 # prints the Muse periodic-run instruction
./board spot view spot.html           # standalone screen with embedded Google Maps
```

Cancelled openings never come back through `import` or `event add` —
re-importing the original post keeps the cancellation, and the
cancellation's source URL and status history are preserved in the
ledger. Reviving requires the explicit `event revive` operation above.
Place-name variants (e.g. 東京駅前 vs 東京駅 前) produce a conflict
warning instead of silently creating a ghost opening. Import warns on
unknown fields and type mismatches instead of silently dropping them,
and imports `visits` too. A ledger with only unverified candidates
reports `candidates_only` (due-check / recommend), not "ok" / "no spots".

Built in, no wiring needed: current location, Instagram posts, and nearby
picks are part of the default flow. `board spot schedule` prints the full
periodic instruction (device location -> `location set`, Instagram posts
with image/caption -> `import`, Places nearby -> `nearby import`, then
`digest` + `view`); the generated screen shows favorite updates, an
Instagram posts grid (image / date / caption / post link, verified shops
only), nearby picks ranked by distance from your current location and
rating, the schedule, and registered shops. Location is stored only in
the local ledger and can be removed with `board spot location clear`;
the CLI itself never fetches location, Instagram, or Places data.

Periodic use: ask Muse to run every morning — `board spot collect`
lists stale accounts with the full fetch procedure, Muse reads those
Instagrams via the connector, imports the raw output, extracts opening
info from new captions, then reports `board spot digest` (next 7 days +
top picks with map links and distances). The digest is a peek/ack diff: notify only
when `should_notify` is true (new, cancelled, changed, or vanished
openings, or a check coming due again), then record `--ack` after
sending. Silence means "no diff since the last ack" — it does not by
itself prove the check ran successfully, so the runner must report
accounts it could not read instead of acking them.
`board spot schedule` prints that instruction verbatim.
The ledger lives at `~/.board-spot-ledger.json` (override with
`BOARD_SPOT_LEDGER`). Sample import JSON: `examples/spot/import.json`
(it carries the evidence fields; replace them with evidence you
actually checked, or the spot imports as unverified).

お気に入り店（`board spot`）: Instagramで見つけたキッチンカー・飲食店を登録すると、
出店情報（いつ・どこで・何時から）を台帳に残し、基準地点からの距離と
Google Mapリンクつきで「今週どこに行くか」をおすすめ順に出します。
登録は証拠ゲート付きです。証拠一式（証拠URL＋種別＋店名一致＋住所一致）が
検証を通った店だけが確認済みとして予定・おすすめ・digest・定期確認に出ます。
証拠なしで登録した店は未確認として除外されます（店名・住所一致は登録者の
自己申告であり、公式サイト・掲載ページの証拠は任意のhttpsホストを受け付ける
ため、公式であること自体の証明ではありません）。
Instagramの読み取りはClaudeが公式コネクタで行います。`board spot collect` が対象店・既知投稿URL・取得開始日入りの自動取得手順を出し、コネクタの生出力は転記せず `board spot import` にそのまま渡せます（登録済み店のみ・既知投稿は要約を守って除外）。出店情報だけ新着キャプションから events JSON で後付けします。
CLI自体はInstagramへアクセスしません（スクレイピングなし）。
場所の緯度経度はPlaces検索かGoogle Mapsリンクから入れ、不明なものは空欄のままです。
中止した出店は import / event add では復活しません（元投稿の再importでも
中止を維持し、中止の根拠URLとstatus履歴は台帳に残ります）。復活は
`board spot event revive` の専用操作のみです。場所の表記ゆれは競合警告を出し、
importの未知フィールド・型違いも無言で捨てず警告します（visitsも取り込みます）。
候補だけの台帳は due-check / recommend で `candidates_only` と言い分けます。
定期実行は `board spot schedule` の指示文をClaudeに設定してください（中身は collect 経由の自動取得）
（毎朝、確認が古い店だけ読んで取り込み、digestの差分 should_notify が
true の時だけ知らせて --ack する。静かな日は「前回ackから差分なし」という
意味で、確認自体の成功保証ではありません。読めなかった店は報告に含めます）。
台帳棚卸しは `board spot audit --json`（登録店・候補・nearby・出店の全数、
所見があれば非ゼロ終了）です。

## 🛡 Guard / 見張り (`board guard`) — missing, totals, rejection

**AI is good at remembering what happened; it cannot notice what did
not happen.** Guard keeps expectations in a ledger and reports what is
overdue, counts every ledger in full (no recall, no mental arithmetic),
and demonstrates the rejection gate that keeps duplicates and
total-mismatched receipts out of your records.

```sh
./board guard expect add --name 給与明細 --every-days 30 --last 2026-11-01
./board guard seen 給与明細 2026-12-01   # record that it arrived
./board guard check                      # overdue expectations, days late (non-zero exit)
./board guard audit --json               # full-population counts/totals across ledgers
./board guard demo                       # missing + duplicate/mismatch rejection, live
```

見張り（`board guard`）: 「来るはずが来ない」はプロンプトに出てこないので、
期待を台帳に置いて遅れ日数つきで検知します（`expect add` / `seen` / `check`、
遅れがあれば非ゼロ終了）。`audit --json` は receipt/voice/meet/spot 台帳全部を
全数集計し、Museは暗算せずこの出力を引用します。重複・合計不一致は台帳に
入れない拒否ゲートは `demo` で実証できます（同じレシート3回で合計不変、
合計不一致は差額つきで拒否）。台帳は `~/.board-guard-ledger.json`
（`BOARD_GUARD_LEDGER` で変更可）。定期実行は毎朝 `board guard check` を回し、
遅れがある時だけ知らせる形を推奨します。

## Also included: Card statements (`board card`)

Import credit-card statements and usage notifications into a local ledger —
no bank login, and card numbers are never asked for or stored (anything that
looks like a 13–19 digit card number is masked automatically).

```sh
# Hand Muse your statement CSV/PDF, or forward a card-usage email, then:
./board card import statement.csv     # UTF-8 / UTF-8 BOM / Shift_JIS CSV
./board card import statement.pdf     # text-based PDF statements
./board card import notice.eml        # card usage notification (.eml / text / JSON)
./board card list                     # show the ledger
./board card summary                  # monthly totals, by merchant and category
./board card summary 2026-12          # one month only
./board card subscriptions            # detect recurring charges / subscriptions
```

- Re-importing the same statement does not create duplicates.
- If a CSV's columns can't be detected, specify them:
  `./board card import file.csv --columns 1,2,3` (date, merchant, amount; 1-based).
- Scanned-image PDFs can't be read; the command explains this and suggests
  importing the CSV statement instead.
- The ledger lives at `~/.board-card-ledger.json`
  (override with `BOARD_CARD_LEDGER`).
- Output is Japanese or English: `--lang ja` / `--lang en`
  (defaults from your locale; non-Japanese locales get English).

カード明細（`board card`）: 明細CSV・PDFやカード利用通知メールをMuseに渡すと、
ローカル台帳に取り込んで月別サマリーや定期課金・サブスク検知ができます。
銀行ログインやカード番号は不要で、番号らしい数字列は自動でマスクされます。

## Internal DB: numbers controlled by SQLite (`board db`)

Aggregates, cheapest prices, and leak detection should not depend on an LLM
doing arithmetic. `board db migrate` copies the receipt / card / voice / meet / watch JSON ledgers
into SQLite (`~/.board.db`, override with `BOARD_DB`), storing every amount
as an integer in minor units (¥258, $2.58 = 258). The JSON ledgers stay
untouched, and after migration every ledger save syncs to the DB
automatically (only when the DB exists). Analysis numbers then come from
SQL queries, and `--json` gives Muse machine-readable output to quote
instead of computing.

```sh
./board db migrate                       # JSON ledgers -> SQLite (idempotent)
./board db status                        # counts, per-currency totals, sync state
./board db analyze --by store            # also: month / item / category / merchant
./board db analyze --by item --month 2026-12 --json
./board db cheapest eggs --json          # cheapest store, latest price, gap to best
./board db leak --json                   # leak detection computed from DB rows
./board db export --receipt-out receipts.json --card-out card.json

# Daily records are text-only: Muse structures one line, the DB holds
# the numbers (due dates, counts, amounts). Tasks/schedules/watch history
# also migrate from the voice / meet / watch ledgers and auto-sync.
./board db add task "Buy eggs" --due 2026-12-20
./board db add warranty "Fridge warranty" --due 2027-01-31 --amount 120 --currency USD
./board db add stock "Eggs" --qty 10 --due 2026-12-25
./board db due --days 7 --json          # overdue + due soon, days-left from SQL
./board db pending --json               # who has not answered (meet)
./board db summary --json               # counts / overdue / warranty annual totals
```

数字はDBで制御します。`board db migrate` でレシート／カード台帳JSONを
SQLite（`~/.board.db`）へ移行し、金額は最小単位の整数で保存します。
台帳JSONはそのまま残り、移行後は各台帳の保存で自動同期します。
集計・底値・漏れ検知の数字はSQLクエリの結果で、`--json` 出力を
Museに引用させる形にしてください（暗算させない）。
日常の記録（約束・予定・保証/契約・在庫・監視履歴）もテキスト1行で
同じDBに入ります。Museが種類・期限・金額・数量に構造化し、期限・件数・
金額はDBが正確に持ちます。

## Also included: Rakuten ROOM (`board room`)

Pick products to introduce, draft the post text, and keep a ledger of what
you posted. Posting itself is manual — this only prepares drafts and
tracks timing (no automated posting, no links embedded).

```sh
# Fetch candidates from the Rakuten Ichiba APIs and score them
# (needs a free applicationId from https://webservice.rakuten.co.jp/)
export RAKUTEN_APP_ID=<applicationId>
./board room fetch --keyword 便利グッズ --top 10 --max-price 10000
./board room fetch --ranking --genre-id 100371 --hits 30 --out candidates.json
./board room select --input candidates.json   # re-score the saved list

# Score and rank product candidates (JSON or CSV: name, price,
# review_count, review_score, rank, season/tags)
./board room select --input products.json --top 10 --season 夏
./board room select --input products.csv --max-price 10000

# Draft an introduction (title, body, hashtags)
./board room draft --name 便利グッズ --price 2480 --category キッチン \
  --points 洗いやすい,省スペース --tags 便利グッズ,キッチン用品

# Ledger of your ROOM posts
./board room add --name 便利グッズ --price 2480
./board room list
./board room react 便利グッズ --reactions 12
./board room stale            # repost candidates (14+ days, default)
./board room sold 便利グッズ   # mark done
```

- `fetch` uses the IchibaItem Search / Ranking APIs (20220601) with your
  `RAKUTEN_APP_ID`; without it, the command prints setup guidance and
  exits without any network access. Options: `--keyword`, `--genre-id`,
  `--ranking`, `--hits` (1–30), `--top`, `--season`, `--max-price`, and
  `--out <file.json>` (saves the shown list in `select` input format).
  No affiliateId is sent and no affiliate/item links are kept.
- Scoring weighs review count, rating, ranking, an easy-to-recommend
  price band (¥1,000–10,000), and season-tag matches, with reasons shown.
- The ledger lives at `~/.board-room-ledger.json`
  (override with `BOARD_ROOM_LEDGER`).
- Output is Japanese or English: `--lang ja` / `--lang en`.

楽天ROOM（`board room`）: 商品候補の選定（価格・レビュー・順位・季節で採点）、
紹介文の下書き、投稿台帳（反応件数と14日後の再投稿目安）ができます。
投稿は手動で、自動投稿やリンク埋め込みはしません。
`board room fetch` は楽天市場API（IchibaItem Search/Ranking）から候補を
取得して採点します。楽天ウェブサービス（webservice.rakuten.co.jp）で無料登録した
applicationId を環境変数 `RAKUTEN_APP_ID` に設定してください。未設定時は
登録手順を表示して終了し、通信はしません。`--keyword` / `--genre-id` /
`--ranking` / `--hits` / `--top` / `--season` / `--max-price` /
`--out <file.json>` が使えます。affiliateId やアフィリエイトリンクは使いません。

## Other commands

```sh
./board build --input examples/sample.json --output dist   # generate pages
./board page --input page.json --output dist               # intro page
./board mercari add --name 商品名 --price 3000              # resale ledger
./board mercari list / stale / sold 商品名
./board x status                                           # read X (no API key)
./board update check                                       # check for a new version
```

Run `./board --help` for the full reference.
