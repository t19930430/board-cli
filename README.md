# board CLI

A lightweight CLI used together with Muse. Paste this repository's GitHub
link into Muse and say "install it" — Muse fetches the binary and wires it
up as a skill.

## Card statements (`board card`)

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

## Rakuten ROOM (`board room`)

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
