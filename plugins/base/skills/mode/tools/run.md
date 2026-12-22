# Run

変更を、test の上ではなく本物の上で動かして見る。動かしたと言えるのは、利用者と同じ入口から入り、変わった振る舞いを自分で見たときだけだ。

1. その repository の動かし方を、この順で探す。先に見つかったものを使う。
   - セッションのスキル一覧にある、その repository の確かめ方のスキル（`verify-<app>`。置き場は `.agents/skills/verify-*/`）
   - その repository の AGENTS.md にある確認方法
   - README、package の scripts、Makefile、CI の設定
2. 面に合わせて動かす。

   | 面 | 動かし方 |
   | --- | --- |
   | CLI、script | 実際の引数で実行し、出力と exit code を見る |
   | library | 公開 API を呼ぶ小さな script を一時ファイルに書いて走らせる |
   | server、API | shell の session を残して起動し、`curl` が応答を返すまで待ってから request を送る |
   | TUI | tty 付きで起動し、入力を送って画面を読む |
   | browser の UI | 画面を 1 枚見るだけなら、`playwright-cli` があればそれで開いて screenshot を撮る。操作して確かめる変更は、ここでは動かさず、手順書の「証拠を足す」段の録画役に任せる |

3. sandbox は、package の取得、port の listen、localhost への接続も拒む。拒まれたら、同じ command を escalation を付けてやり直す（`rules.md` の「sandbox と承認」）。`playwright-cli` は毎回 escalation を付ける。
4. 起動した process は、確かめ終えたら必ず止める。
5. 実行した command と、実際の出力（長ければ最後の 40 行）を控える。

動かせなかったときは「確認できなかった」と、届かなかった理由を書く。test が通ったことで代えない。
