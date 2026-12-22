# Skill mechanics

`playbooks/authoring-a-skill.md` の 1 が指す、Codex に固有の事実。書く文書が skill のときに何が変わるかを扱う。確かめた版は codex-cli 0.179.0 で、食い違ったら実物に合わせる。モデルに見える入力は `codex debug prompt-input` が、model を呼ばずに出す。

## Codex が skill にすること

- モデルに見える一覧は、名前と場所だけだ：`base:<名前>: (file: <root>/<名前>/SKILL.md)`。`description` は出ない（`omit_skill_descriptions` が既定で有効）。だから、いつ使うかを決めるのは、名前と、入口の対応表の行だ。`description` は、人が `$` の picker で読む 1 行になる。
- skill を使うとき、モデルは `SKILL.md` を自分で読む。ユーザーが `$base:<名前>` と打つと、本文がその turn に差し込まれる。
- 本文には何も置き換えられない。引数も、command の出力の差し込みも、ディレクトリの変数もない。依頼の文が引数だ（「依頼が名指しした PR、なければ今の branch の PR」）。先に読む状態は、最初の段に command として書く。
- 相対パスは `SKILL.md` のディレクトリから解決される。本文の最初にその 1 行を置き、`references/x.md`、`scripts/x.sh` と書く。script は interpreter で走らせる（`bash scripts/x.sh`）。実行ビットが install で残る保証がない。config のファイルの中に書くパスは絶対パスが要るので、`<scripts/x.js の絶対パス>` と書く。
- fork も、skill ごとの道具の一覧も、skill ごとの hook もない。きれいな文脈は本文が頼む subagent で、guardrail は本文の文だ。
- frontmatter で読まれるのは `name`、`description`、`metadata.short-description` だけ。`description` は 1 行、1024 文字未満、山括弧なし。隣の `agents/openai.yaml` が、`interface.display_name`、`interface.short_description`（25〜64 文字）、`interface.default_prompt`（`$<名前>` を含む）と、`policy.allow_implicit_invocation` を持つ。

## Invocation

選択肢は 2 つで、2 種類の load を引き換えにする。

- 一覧に出る skill（既定）は、agent が自分の判断で読め、ほかの文書からも名前で届き、ユーザーも `$<名前>` で呼べる。払うのは、一覧の 1 行分の context load だ。一覧には説明が出ないので、名前だけで役目が分かるようにし、入口の対応表に行を置く。
- 一覧から外した skill（`agents/openai.yaml` の `policy.allow_implicit_invocation: false`）には、`$<名前>` を打つ人間だけが届く。context load はゼロだが、その skill があることを覚えておく index は人間になる。入口の `mode` がこれだ。SessionStart の hook が本文を読み込むので、一覧からもう一度読ませない。

一覧に出すのは、agent が自力で届く必要があるときか、ほかの文書が届く必要があるときだけ。手で起動するだけなら外して、context load を払わない。

2 つの外した skill がどちらも必要とする reference は、どちらにも置けない。skill の仕組みの外にある普通のファイルへ出す。入口のディレクトリの `playbooks/`、`tools/`、`principles/` がそれで、どの skill からも相対パスで指せる。

## 役のファイル

- plugin は agent の定義を同梱できない。`spawn_agent` が受けるのは、`task_name`、`message`、`fork_turns`（`all` か `none`）、`model`、`reasoning_effort` だ。役は、kickoff の 1 行目で読ませるファイルで渡す（`rules.md` の「subagent」の表）。
- 道具の制限、turn の上限、worktree の隔離は、どれも仕組みとしては効かない。subagent は親と同じ作業ツリーと sandbox で始まる。守らせたいことは、役のファイルの文に書く。
- モデルを分けたい役は、起動する側が `model` か `reasoning_effort` を渡す。値は `rules.md` の表の 1 か所にだけ書く。
- subagent では SessionStart の hook が走らない（代わりに SubagentStart が走る）。`fork_turns` が `none` なら、入口も会話も届かない。`all`（既定）は、親の会話をすべて引き継ぐ。

## hook

- 置き場は plugin の `hooks/hooks.json`。トップレベルは `description` と `hooks` だけで、ほかの key があるとファイルごと読まれない。
- handler は `command` の文字列 1 つだ。`args` は黙って無視される。`${PLUGIN_ROOT}` は command の中で plugin のディレクトリに置き換わり、同じ名前の環境変数にも入る。
- SessionStart の stdout は、平文なら文脈に入る。約 2,500 token（10,000 byte。文字数ではない）を超えると、中ほどが切られて、先頭と末尾とファイルのパスに置き換わる。全文を届けるには handler に `additionalContextLimit: 0` を書く。
- 圧縮のあと、SessionStart は `source: compact` でもう一度走る。
- Stop の stdout は JSON だけだ。平文は error になる。ユーザーに見せる文は `systemMessage` に入れる。
- plugin の hook は、ユーザーが `/hooks` で承認するまで走らない。plugin のどのファイルが変わっても、承認し直しになる。
