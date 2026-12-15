# Cantonese context suggestions · 粵拼聯想

This optional Weasel add-on uses up to three recent selections to rank
the next word as you type. It works offline. The filter keeps a short
in-memory buffer per Rime session and writes no history to disk.
Rime's own user dictionary remains independent.

The buffer is cleared when Rime reports a non-Han commit, an unhandled
key press or an ASCII mode change. It expires on next use after 30
seconds without a commit. The filter cannot see the document or guarantee
that it receives mouse clicks or application focus changes. If the cursor
moves, context can briefly refer to the old location.

## Install on Windows

1. Open Weasel's user folder (小狼毫 → 用户文件夹). Back up your custom YAML.
2. Copy all three Lua files in this folder's `lua` directory into the user
   folder's `lua` directory. Keep any other Lua modules.
3. Copy `jyut6ping3.custom.yaml` beside that directory. If the file already
   exists, merge the entries into the existing `patch:`. If you already have
   a `switches/+` list, append any missing switches to it. Keep just one copy of each key.
4. Redeploy (重新部署) and choose 粵語拼音. Requires librime-lua with module
   loading. Tested with Weasel 0.17.4 and the ranked Cantonese dictionary.

Use the Rime menu to switch between 聯想開 and 聯想關. It defaults to on
when the schema loads. Choose 多詞 for up to three selections or 單詞 for
only the last selection. When upgrading, copy all three Lua files and add any missing switches to the existing switches/+ list. To uninstall, remove the added patch entries and
the three Lua modules, then redeploy.

## Predictive completion

With 聯想開 and 補全開, select a word and type at least two letters of the
next word. A matching completion may appear in the second slot. The arrow
shows the remaining letters. Select the suggestion with 2 or keep typing.
The first candidate stays in place. Later candidates may move down.
Switch to 補全關 to keep contextual ranking without extra completions.

| Already selected | Type | Second candidate | Remaining keys |
| --- | --- | --- | --- |
| 返 | uk | 屋企 | kei |
| 影 | so | 相 | eng |
| 打 | di | 電話 | nwaa |
| 睇 | di | 電視 | nsi |
| 電腦 | ci | 程式 | ngsik |
| 畫面 | ci | 清晰 | ngsik |

Try Backspace after uk to remove the suggestion or Escape to cancel the
composition. Entering an explicit tone or apostrophe bypasses prediction.
The candidate is only offered if there is a native result. It never commits
itself. With no recent selection, the filter supplies no completions.

The index contains 34,899 combinations of preceding text and two initial
letters. Each stores at most 12 continuations from weighted Cantonese entries
or curated pairs. The filter matches the rest of the typed prefix at runtime.
Run `python3 scripts/build_completions.py` after changing the inputs.

### Completion benchmark

[The test cases](completion-cases.txt) use four space-separated fields for
the prior keys, prior selection, next keys and target. They include the 118
single-selection examples and 100 longer words from the earlier Cifu sample
split after their first character. There are 216 distinct cases. Two repeats
are preserved for replay and only their first occurrence is scored.

In Weasel 0.17.4 with eight candidates per page, compare against Phase 1
(commit 1ff5e59). At each prefix, record the first 40 candidates. For each
target, take the minimum of typed letters plus page advances plus one
selection key. This measures the shortest available path once the context
has been committed. It excludes the preceding word, reaction time, corrections
and time spent reading suggestions. These are familiar combinations from
the dictionary, not unseen conversation.

| Result | Phase 1 | Phase 2 |
| --- | ---: | ---: |
| Reachable within the recorded menus | 182/216 | 214/216 |
| Keys for the same 182 reachable targets | 785 | 548 |
| First candidate changed across 1,020 prefixes | — | 0 |

119 paths got shorter and 63 were unchanged. 32 additional targets became
reachable and two remained absent. The latter groups are excluded from the
30.2% savings figure. The 25% target applies to comparable continuations only.

### Replay on Windows

Run from the repository root with 64-bit PowerShell 7 and Python 3.
Use two new directories. Each run creates an isolated profile. No personal
dictionaries are required. Pass `-Weasel` with the installation directory
if the default Weasel 0.17.4 path differs. Keep the same page size and shared
data. These runs compare the current switch settings.

```powershell
pwsh -File scripts/trace_completions.ps1 -ProfilePath ../off -DisableCompletion > off.tsv
pwsh -File scripts/trace_completions.ps1 -ProfilePath ../on > on.tsv
python scripts/score_completions.py off.tsv on.tsv
```

Each trace line starts with the case followed by a tab-separated menu per
letter. Vertical bars separate candidates. A missing setup selection fails
scoring so that a skipped test cannot inflate the result.

## Try several selections

Commit each part separately. Type the final code without a tone.

| Selections in order | Next input | Preferred result |
| --- | --- | --- |
| 三 → 文 | zi | 治 |
| 中 → 文 | zi | 字 |
| 魚 → 我 → 唔 | sik | 食 |
| 英文 → 我 → 唔 | sik | 識 |
| 買 → 多 → 一 | fan | 份 |
| 等 → 多 → 一 | fan | 分 |

A selection can contain several characters. The filter tries the longest
matching sequence of recent selections first, then backs off to a shorter
suffix. The 三文 and 中文 examples come from the generated vocabulary. A
small set of additional rules covers food topics and quantities. It cannot
infer arbitrary sentence meaning. An earlier selection can still be a
misleading clue.

## Try two separate inputs

Select the first word, then type the next code without moving the cursor.
Context ranking reorders existing options. It never inserts a word on its own.

| Last selection | Next input | Suggested first |
| --- | --- | --- |
| 我 | soeng | 想 |
| 影 | soeng | 相 |
| 正 | soeng | 常 |
| 想 | sik | 食 |
| 唔 | sik | 識 |
| 白 | sik | 色 |
| 睇 | hei | 戲 |
| 天 | hei | 氣 |
| 電腦 | cingsik | 程式 |
| 畫面 | cingsik | 清晰 |

## How it works

The generator combines explicit Jyutping readings in this fork with words
weighted at least 500 in the Cantonese frequency table. It matches a whole
prefix and the untoned spelling of the remaining one or two
characters. When several words compete, the leading one needs three times
the next weight. A short list of editorial preferences handles other common
combinations. No Microsoft or Sogou dictionary is included.

Only full candidate spans are eligible. The filter looks at up to 20 native
candidates, stopping at completions, partial spans and learned multi-character
entries. It leaves the remaining order intact. It can override a learned
single character. Explicit tone keys and apostrophes bypass the hints.

From the repository root, run `python3 scripts/build_context.py` after editing
`scripts/context_pairs.txt` or updating the dictionaries. Keep the resulting
Lua table and filter together.

## Multi-selection tests

Use [the paired examples](multi-examples.txt) from left to right. Each pair
contains keys and target text. Choose the specified candidate for each pair
except the last, then compare the first result to the last target. Start a
new Rime session for each line. Use clean, separate profiles with the same
shared data and test order. The baseline is commit 8377458.

| Weasel 0.17.4 | One selection | Up to three |
| --- | ---: | ---: |
| Hand-picked examples, including explicit preferences | 14/21 | 21/21 |
| Additional word splits | 70/99 | 93/99 |

The additional set used the 100 highest combined adult spoken and written
[Cifu](https://github.com/gwinterstein/Cifu) scores among three- and four-character
entries with one untoned spelling in the words table, excluding the hand-picked
words. The setup for 幼稚園 failed in both profiles because 幼 was unavailable
within the first 80 candidates for jau. The reference words can occur in the
hint table. These checks measure reconstruction of known phrases, not general
conversation accuracy.

For reset checks, commit 影 and type soeng. Expect 相. Repeat with a Backspace,
Return, arrow key, punctuation or a 31-second pause between them. Verify
the previous hint no longer wins. After 三 → 文, switching to 單詞 before zi
should give 字. With 聯想關, verify that 影 no longer promotes 相.

## Original single-selection tests

The two columns of each input step in the sample file are the typed keys and
the selected or expected text. Start a new session for each row, select the
given first candidate by text, then compare the first result for the next code.
Use separate clean user directories for the two configurations.

| Split | Ranked baseline | With context |
| --- | ---: | ---: |
| 118 hand-picked examples including editorial hints | 64 | 113 |
| 199 additional common two-character words | 120 | 192 |

The additional examples used adult spoken plus written frequency from
[Cifu](https://github.com/gwinterstein/Cifu) to select common two-character
words with a single untoned spelling in the fork, excluding the first set.
One of 200 first characters was unavailable within 80 candidates and omitted.
These are word-splitting tests. They favor known collocations and do not
measure free-form sentence prediction. Weasel's first five results also
matched the baseline for 3,648 inputs with no prior selection.
