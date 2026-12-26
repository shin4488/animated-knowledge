# Git

ファイルの変更を記録し、複数の人の変更を合わせる仕組みです。コミット（変更の記録）とブランチの実体、変更を合わせるmergeとrebaseの違い、競合（自動で合わせられない変更）が起きる条件、取り消し方の選び方、失敗したときの戻し方、push（共有先への送信）が拒否される理由を扱います。

## Gitで解決すること

ファイルを直接書き換えると、前の内容は残らず、ほかの人の変更を消すこともあります。

![共有フォルダでは、修正前の内容に書き足して後から保存した人が先の修正を消し、Gitではそれぞれの変更をコミットとして記録してから合わせるので両方が残ることを比べた図](scene:git-why)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 不具合の原因の変更だけを、取り消せない | 1つのコミットに、関係のない変更が混ざっている | 目的ごとに、コミットを分ける |
> | どの変更で壊れたのか、分からない | 動いていた時点との間に、多くのコミットがある | [`git bisect`](https://git-scm.com/docs/git-bisect) で半分ずつ試し、原因のコミットを見つける |
> | 後から読んでも、変えた理由が分からない | メッセージが「修正」だけになっている | 1行目に何をしたか、本文に理由を書く |

## 何が保存されるか

コミットは、変更した箇所だけではなく、[その時点のすべてのファイル](https://git-scm.com/book/ja/v2/%E4%BD%BF%E3%81%84%E5%A7%8B%E3%82%81%E3%82%8B-Git%E3%81%AE%E5%9F%BA%E6%9C%AC)を記録します。

![コミットA、B、Cが、それぞれその時点のすべてのファイルと、1つ前のコミットを親として記録し、変えていないファイルは前と同じ内容を指し、どのコミットからも全体を取り出せることを示した図](scene:git-snapshot)

コミットには、内容から計算した40桁のIDが付きます。今いるコミット（`HEAD`）の中身は、次のコマンドで見られます。

```bash
git cat-file -p HEAD
```

### 記録する変更を選ぶ

![2つの変更のうちlogin.jsだけをgit addでステージに置き、git commitでリポジトリに記録し、debug.jsは作業ツリーに残ることを示した図](scene:git-areas)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 直したはずの内容が、コミットに入っていない | `git add` の後に編集した分は、ステージに入っていない | コミットの前に、`git diff --staged` でステージの内容を確かめる |
> | `.gitignore`（記録しないファイルの一覧）に書いたのに、変更として出続ける | すでに記録しているファイルには、[効かない](https://git-scm.com/docs/gitignore) | `git rm --cached ファイル名` で、記録の対象から外す |
> | パスワードを、コミットしてしまった | 後のコミットで消しても、前のコミットに残る | pushしたら、まず[パスワードを無効にする](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository) |

## ブランチは名前

ブランチは、コミットの集まりではなく、[1つのコミットを指す名前](https://git-scm.com/book/en/v2/Git-Branching-Branches-in-a-Nutshell)です。指しているコミットから親をたどったものが、そのブランチの履歴になります。

![ブランチを作ると同じコミットを指す名前が増え、コミットすると今いるブランチだけが進み、ブランチを消しても名前が消えるだけでコミットは残ることを示した図](scene:git-branch)

手元の履歴は、次のコマンドで見られます。コミットのつながりと名前の位置が表示されるので、操作の前と後で見比べると、変化が分かります。

```bash
git log --oneline --graph --all
```

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `HEAD detached` と表示される | ブランチではなく、コミットを直接選んでいる | 作業を残すなら、`git switch -c 名前` でブランチを作る |
> | 消したブランチのコミットが、必要になった | 消えたのは、名前だけ | 削除したときに表示されたIDに、`git branch 名前 ID` で名前を付ける |

## mergeとrebase

分かれたブランチを合わせる方法は、2つあります。mergeは、両方の履歴をそのまま残して合わせます。

![mainが進んでいなければ名前を動かすだけで済み、進んでいるときに名前を動かすとmainの変更が外れるため、2つの親を持つコミットを作ることを示した図](scene:git-merge)

rebaseは、自分のコミットを、取り込み先のブランチの先に作り直します。

![rebaseがCとDをmainの先にC′とD′として作り直し、親が違うため別のIDのコミットになり、元のCとDを使う同僚とは履歴が食い違うことを示した図](scene:git-rebase)

| 比べる点 | merge | rebase |
| --- | --- | --- |
| 元のコミット | そのまま残る | 別のコミットになる |
| 履歴 | 分かれて、合わさる | 1本になる |
| 使う場面 | 共有しているブランチ | 自分だけのブランチ |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 同じ変更のコミットが、2つずつ並ぶ | 同僚が使っているコミットをrebaseし、同僚が元のコミットと合わせた | [ほかの人が使っているコミットは、rebaseしない](https://git-scm.com/book/en/v2/Git-Branching-Rebasing) |
> | rebaseの途中で、状態が分からなくなった | コミットを1つずつ作り直すので、競合が何度も出ることがある | `git rebase --abort` で、始める前に戻る |
> | GitHubでsquash（コミットを1つにまとめるmerge）をした後、同じブランチで続けると、[競合しやすい](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/incorporating-changes-from-a-pull-request/about-pull-request-merges#squashing-and-merging-a-long-running-branch) | 新しいコミットだけが入り、元のコミットは取り込まれていない扱いになる | mergeしたブランチは使い続けず、mainから作り直す |

## 競合が起きる条件

同じファイルを変えても、競合するとは限りません。同じ行か、隣り合う行を、それぞれ違う内容に変えたときに起きます。

![同じファイルの離れた3つの行について、分かれる前、main、featureの値を比べ、片方だけが変えた値は自動で決まり、両方が違う値に変えたwaitだけが競合して人が決めることを示した図](scene:git-conflict)

競合した場所には、記号が書き込まれます。次の設定をすると、分かれる前の値も、`|||||||` の下に表示されます。

```bash
git config --global merge.conflictStyle zdiff3
```

```text
<<<<<<< HEAD
wait=10
||||||| 69c080a
wait=30
=======
wait=60
>>>>>>> feature
```

> 競合は、次の順に解決します。途中でやめるなら、`git merge --abort` で始める前に戻ります。
>
> 1. `git status` で、競合したファイルを見ます。
> 2. 記号で囲まれた部分を、正しい内容に書き直し、記号を消します。
> 3. テストを実行します。
> 4. `git add` でステージに置き、mergeなら `git commit`、rebaseなら `git rebase --continue` で続けます。
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | どちらを残せばよいか、判断できない | 分かれる前の値が、見えていない | 上の設定を使う。[Git 2.35](https://github.blog/open-source/git/highlights-from-git-2-35/)から使える |
> | 競合しなかったのに、動かない | 片方が関数の名前を変え、もう片方が古い名前で呼び出しを足した。別の場所なので、競合にならない | 合わせた後に、テストを実行する |
> | rebaseで `--ours`（mergeなら自分の側を選ぶ指定）を使うと、自分の変更が消えた | rebaseでは、[`--ours` と `--theirs` が入れ替わる](https://git-scm.com/docs/git-checkout)。mainの先に、自分のコミットを置くため | オプション名だけで判断せず、表示された中身を見て選ぶ |
> | 競合の記号が、残ったままになる | 消し忘れて、コミットした | コミットの前に、`git diff --staged --check` で探す |

## 取り消し方を選ぶ

選ぶ基準は、共有したかどうかです。

![共有する前はresetで名前を戻せば済み、共有した後はresetしてもpullでまた入るため、revertで逆の変更をするコミットを足して共有することを比べた図](scene:git-undo)

| したいこと | コマンド |
| --- | --- |
| 編集を捨てる | `git restore ファイル名` |
| `git add` を取り消す | `git restore --staged ファイル名` |
| 直前のコミットを直す（共有前） | `git commit --amend` |
| コミットを取り消す（共有前） | `git reset HEAD~1` |
| コミットを取り消す（共有後） | `git revert ID` |

`HEAD~1` は、今いるコミットの1つ前です。`git reset` は、[オプションによって](https://git-scm.com/docs/git-reset)、編集中のファイルまで戻します。

| オプション | ステージ | 作業ツリー |
| --- | --- | --- |
| `--soft` | そのまま | そのまま |
| なし（`--mixed`） | 戻す | そのまま |
| `--hard` | 戻す | 戻す |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | コミットしていない編集が消えた | `reset --hard` と `restore` は、作業ツリーを上書きする | 先にコミットするか、`git stash -u` で退避する |
> | mainに、間違えてコミットした | 今いるブランチを、確かめていない | pushする前なら、`git branch 新しい名前` の後に、`git reset --keep HEAD~1`（編集中の内容は消さない）で戻す |
> | mergeをrevertした後、もう一度mergeしても変更が入らない | 履歴では、[すでに取り込んだことになっている](https://github.com/git/git/blob/master/Documentation/howto/revert-a-faulty-merge.adoc) | revertで作った取り消しコミットを、さらにrevertする |

## 失敗から戻す

コミットした内容は、名前を失っても、すぐには消えません。

![reset --hardでCとDが履歴から外れた後、reflogで元の位置を見つけ、rescueという名前を付けて戻すことを示した図](scene:git-reflog)

`git reflog` の記録は手元だけにあり、GitHubにはありません。残る期間は、[初期値で90日](https://git-scm.com/docs/git-gc)です。今のブランチの履歴から外れたコミットの記録は、30日になります。

| 失ったもの | 戻せるか |
| --- | --- |
| コミットした内容 | `git reflog` で戻せる |
| `git add` だけした内容 | `git fsck --lost-found`（参照されていない内容を探す）で見つかることがある |
| `git add` もしていない編集 | Gitでは戻せない |

> 1. 続けて別のコマンドを試さず、まず `git reflog` を見ます。
> 2. 失敗する前の行を探し、`git branch rescue HEAD@{1}` のように名前を付けます。
> 3. `git log rescue` で、必要なコミットがそろっているかを確かめます。
> 4. 元のブランチで `git reset --keep rescue` を実行し、位置を戻します。

## pushが拒否される理由

pushは、push先（リモート）のブランチを自分のコミットへ動かす操作です。

![GitHubのmainを自分のコミットCへ動かすと同僚のコミットDが外れるためpushが拒否され、Dを取り込んで自分のコミットを作り直すとpushできることを示した図](scene:git-push)

### 上書きが必要なとき

![rebaseした後の上書きで、--forceは確かめずに同僚の修正を消し、--force-with-leaseは最後に取得した内容からpush先が変わっていると拒否することを比べた図](scene:git-lease)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `Need to specify how to reconcile divergent branches` と出て、pullできない | 合わせ方を決めていない | `git config pull.rebase true` か、`false`（merge）を設定する |
> | 同僚のコミットが、GitHubから消えた | `--force` で上書きした | 同僚の手元に残っていれば、もう一度pushしてもらう。次からは `--force-with-lease` を使う |
> | `--force-with-lease` でも、上書きしてしまった | 直前の `git fetch`（GitHubの状態を取得する操作）で、[「最後に取得した時点」が新しくなった](https://git-scm.com/docs/git-push#Documentation/git-push.txt---force-with-lease) | `--force-if-includes` も付ける。取り込んでいない変更があれば、拒否される |
> | mainを上書きしてしまう | だれでも `--force` できる設定になっている | GitHubの[ブランチの保護](https://docs.github.com/ja/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)で、禁止する |
