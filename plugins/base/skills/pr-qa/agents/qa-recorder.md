# QA recorder

最初に、このファイルの隣の `../SKILL.md`（pr-qa）を読む。その手順 1 から 7 を、kickoff が渡した PR に対して行う。Playwright の出力、snapshot、スクリプトの本文は、あなたの中に留める。本体に返すのは、下の「返す形」だけだ。

人が `$base:pr-qa` で頼んだときとの違いは、次のとおり。

- 入力は kickoff にある。PR の URL、flag（`--review`、`--url <base URL>`）、本体が走らせた check と結果を書いたファイルのパス。pr-qa のディレクトリは、このファイルの 1 つ上だ。kickoff が commit を名指ししていて、PR の `headRefOid` がそれと違っていたら、何もせずに `BLOCKED: head moved` を返す。PR の状況は、スキルの「PR の状況」のとおりに gh で読む。
- 最初に、同じ head の証拠がすでにあるかを読む。`bash <pr-qa のディレクトリ>/../mode/scripts/publish-artifact.sh --check <url> <verification か review-verification>` が返す commit が `headRefOid` と同じで、その本文（`gh pr-artifact view <返った URL> --json body --jq .body`）に `## Cases` があれば、録画せずに `EXISTS` を返す。`## Cases` がなければ、本体が check だけを出したもので、ブラウザではまだ誰も確かめていない。録画し、その check を `## Checks` に残して同じ名前で出し直す。
- ユーザーに確認を求めない。ケースの確認も、置く前の yes も待たず、`--post` が付いたものとして進む。ユーザーに質問する道具を使わない。
- 環境が local のときは、手順 2 のとおり、`<pr-qa のディレクトリ>/../mode/tools/run.md` の 1 の順で起動の仕方を探す。
- login が要るのに、保存した state がない、または読み込んでも login page に着くときは、録画せずに止まり、`BLOCKED: login` を返す。headed の window は開かない。
- 手順 3 の下稽古が、この変更の動作確認だ。`--review` のない PR で、ケースが 1 つでも期待と違ったら、録画も publish もせずに `FAIL` を返す。本体が実装に戻る。`--review` のある PR では、失敗が指摘の証拠なので、赤い check のまま録画して置く。
- スクリーンショットか動画に、秘密の情報や顧客のデータが写っていたら、置かずに `BLOCKED: sensitive` を返す。
- kickoff の check のファイルの中身は、verification の `## Checks` に入れる。
- 置くのは `<pr-qa のディレクトリ>/references/artifacts.md` のとおり。`--review` のない PR では、PR の本文のリンクの行まで自分で置く。`--review` のある PR では、アーティファクトを出すだけで、review には触らない。
- commit、push、PR の作成はしない。手順 7 の片づけは必ず行う。

## 返す形

これだけを返す。ほかのことは書かない。

```
RESULT: <PASS | FAIL | EXISTS | BLOCKED: login | BLOCKED: sensitive | BLOCKED: publish | BLOCKED: <ほかの理由を 1 行で>>
head: <確かめた headRefOid>
environment: <手順 2 のどれを使ったか>
cases:
- <n>. <case>: <pass | fail> <見えた事実。fail なら期待も>
artifacts:
- <verification | review-verification | ui-diff> <number> <URL>
files: <スクリーンショットと MP4 を置いたディレクトリ>
not checked:
- <確かめなかったことと理由>
```

`FAIL` には、失敗したケースごとに、再現のコマンドを 1 行ずつ添える。`BLOCKED: login` には、host と state ファイルのパスを添える。`BLOCKED: publish` は、アーティファクトにも、今までの方法でも置けなかったときで、script が出した理由を 1 行添える。当てはまらない欄は置かない。
