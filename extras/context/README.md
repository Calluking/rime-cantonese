# Cantonese context suggestions · 粵拼聯想

This optional Weasel add-on uses up to three recent selections to rank
the next word as you type. It works offline. The filter keeps a short
in-memory buffer per Rime session. Optional personal learning stores
separate preference records described below.
Rime's own user dictionary remains independent.

The buffer is cleared when Rime reports a non-Han commit, an unhandled
key press or an ASCII mode change. It expires on next use after 30
seconds without a commit. The filter cannot see the document or guarantee
that it receives mouse clicks or application focus changes. If the cursor
moves, context can briefly refer to the old location.

## Install on Windows

1. Open Weasel's user folder (小狼毫 → 用户文件夹). Back up your custom YAML.
2. Copy all nine Lua files in this folder's `lua` directory into the user
   folder's `lua` directory. Keep any other Lua modules.
3. Copy `jyut6ping3.custom.yaml` beside that directory. If the file already
   exists, merge the entries into the existing `patch:`. If you already have
   a `switches/+` list, append any missing switches to it. Keep just one copy of each key.
4. Redeploy (重新部署) and choose 粵語拼音. Requires librime-lua with module
   loading. Tested with Weasel 0.17.4 and the ranked Cantonese dictionary.

Use the Rime menu to switch between 聯想開 and 聯想關. It defaults to on
when the schema loads. Choose 多詞 for up to three selections or 單詞 for
only the last selection. When upgrading, replace all nine modules and
merge the new processor and switches into your patch. Avoid duplicate YAML
keys. If another processor uses the same insertion point, keep the F6
processor first and put the other at the next position. To uninstall,
remove this add-on's patch entries and nine modules, then redeploy.

## Phase 4 Cantonese sentences

Choose 粵句開 in the Rime menu to try the experimental sentence decoder.
It defaults to off. Type `ngotingjatsoengheoisikfaan` in one composition.
A suggested sentence marked 粵句 comes before the native result. The
original remains selectable. This switch is independent of 聯想開 and
個人開. See [the model notes](../sentences/README.md) for sources,
evaluation and limitations.

## Phase 3 personal learning

Personal learning is **off by default**. With 聯想開, choose 個人開 in
the Rime menu. To start enabled on future schema loads, change only
`cantonese_personal` to `reset: 1` in your custom patch and redeploy.
Choose 個人關 to pause both recording and ranking. Switching clears the
short context buffer. Native Rime learning continues independently.

For example, commit 唔, type `sik` and select 食. Repeat the same pair.
The third time, 食 should come first even when the built-in context hint
favors 識. Choosing another candidate once cancels the old preference.
Choosing it twice makes it the new preference. This works only when the
desired text already appears among eligible candidates for the spelling.
It cannot substitute arbitrary synonyms with different Jyutping.

The key combines the last selection and 2–24 plain letters. Both selections
must contain 1–4 basic Han characters. The filter checks up to 20 full-span
candidates, respecting the existing stop conditions for completions and
learned multi-character words. Explicit tones, reverse lookup, partial
selections, F6 insertions and displayed suggestions do not train it.
Strength caps at three confirmations and drops by one each week of
inactivity. A strength below two has no ranking effect. Expired entries
are pruned at the next eligible commit.

### Data and reset

The add-on stores up to 256 associations per Rime user folder in
`cantonese-preferences-v1.txt`. Each record contains two fingerprints, a
count and a timestamp. They can reveal likely words through guessing.
Treat this file and its temporary copies as private. No network service
is used. Any external tool backing up the folder may copy these files.
If the folder is unwritable, learning may last only for the current process.

To forget preferences, exit the Weasel input service and run the following
from this add-on directory with the actual user folder. Restart Weasel
afterward. The script removes only this feature's file and its `.tmp` and
`.bak` copies. It leaves native dictionaries and custom switches alone.
Use 個人關 to prevent new learning.

```powershell
pwsh -File ./reset-personal.ps1 -ProfilePath "$env:APPDATA/Rime"
```

### Personalization benchmark

Two separate simulated users made opposite choices for each of 12 cases.
The cases deliberately pair ambiguous spellings with different preceding
selections. Each round uses fresh sessions in the same profile. Rounds
0–3 select the target and round 4 only inspects the result.

| First choices across the two profiles | After four confirmations |
| --- | ---: |
| Native ranking with the context switch off | 12/24 |
| Phase 2.5 at c34928f | 12/24 |
| Phase 3 with 個人關 | 12/24 |
| Phase 3 with 個人開 | 24/24 |

The first two rounds matched the disabled control. After two confirmations
the enabled profiles gained 13 first choices with zero losses (11 to 24).
After four, they gained 12 with zero losses. All 24 survived restarting
the test process. Reversing the first profile reached 12/12 new choices
after two confirmations. Eight unrelated cases retained their first choices
and target ranks. Simulating 15 days of inactivity removed the second
profile's ranking advantage. Reset preserved all 28 native dictionary files
by SHA-256. These are synthetic preference tests, not conversation accuracy.

A separate sequential run on Weasel 0.17.4 measured the first profile.
Letter processing through first candidate retrieval took 8.05/9.72 ms
(median/p95) with learning off and 8.64/13.35 ms with it on. Selection
through commit retrieval took 8.51/10.07 ms off and 11.62/16.69 ms on.
These timings exclude startup and use a small store. They do not measure
UI rendering or full-capacity write costs. The shared test installation
lacked the optional Cantonese emoji configuration.
Tested rime.dll SHA-256
`2D8F1BC3737635A11D9FB1BFCA4DC9E70533633930A8A0142A81CA879C39C45B`.

From the repository root use PowerShell 7 and a new directory for each
training run. Repeat the first two commands with `-Reverse` and new paths
for the opposing profile. Use `-Learning native` to disable context ranking.
The columns are prior keys, prior text, next keys, choice A and choice B.

```powershell
pwsh -File scripts/trace_completions.ps1 -ProfilePath ../offA -Learning off > offA.txt
pwsh -File scripts/trace_completions.ps1 -ProfilePath ../onA -Learning on > onA.txt
python scripts/score_preferences.py offA.txt onA.txt
pwsh -File scripts/trace_completions.ps1 -ProfilePath ../onA -Learning on -Probe
pwsh -File scripts/trace_completions.ps1 -ProfilePath ../onA -Learning on -Probe -Cases extras/context/preferences-control.txt
pwsh -File scripts/trace_completions.ps1 -ProfilePath ../onA -Learning on -Retrain -Reverse
```

Only use disposable test folders. A probe still commits setup selections to
Rime. The replay refuses to reopen folders without its synthetic test marker.

## Phase 2.5 shortcuts

All three switches default to on. 聯想關 or 補全關 disables all three.
You can also switch each one off independently.

| Switch | Try it | Expected behavior |
| --- | --- | --- |
| 單鍵開 | Select 返, type `u` | Press 2 for 屋企 |
| 續詞開 | Type `faan`, look for 返 with `F6→屋企`, select 返 | Press F6 immediately to commit 屋企 |
| 簡拼開 | Type `ndgj` or `ngdj` | Look for 我哋今日 marked 簡 |

The F6 hint appears in a candidate comment **before** the first word is
committed. Some clients hide comments. The shortcut only works for a marked
selection, on the next key press within five seconds. Other keys, option
changes and expiry cancel it. No text is inserted automatically. If your
application uses F6, choose 續詞關. For a quick check, repeat the example
after Backspace or a six-second pause. F6 should no longer insert 屋企.

Run `python3 scripts/build_shortcuts.py` to rebuild 32,498 entries from the
fork's readings, frequency table and context preferences. A competing
reading must lose by at least a factor of two for the leading text to be
included. The generator skips initials that are full spellings. Handwritten
phrase combinations in `cantonese_initials.lua` can also offer common
readings alongside native results. Shortcuts preserve the first candidate
and can move lower choices down. The 32 F6 suggestions are curated separately.

### Whole-message replay

| Sample | Full spelling + one confirmation | Phase 2 | Phase 2.5 | Fewer keys vs Phase 2 |
| --- | ---: | ---: | ---: | ---: |
| 40 development messages | 578 | 295 | 251 | 14.9% |
| 20 additional messages | 357 | 202 | 192 | 5.0% |
| Combined | 935 | 497 | 443 | 10.9% |

All 60 outputs matched in both versions. 25 paths got shorter, 33 stayed
the same and two got longer. Savings against the theoretical full-spelling
reference rose from 46.8% to 52.6%. Phase 2 already supports native initials.
Neither sample needed F6. We tested F6 separately in Weasel 0.17.4.

These small scripted samples overlap common phrases used in development.
Each line gives the desired text followed by one untoned syllable per
character. The replay knows the target. It probes prefixes of initials and
full spellings, greedily favoring more matching characters per key within
the first 40 candidates, stopping early on a complete match. It replays
the chosen letters, page advances (eight results per page) and selection
keys and checks the actual commit. Probes, reading time and corrections
are excluded. Results do not estimate real-world typing speed.

Run each command with a fresh profile. Repeat with `messages-extra.txt` and
two different profile paths for the additional sample.

```powershell
pwsh -File scripts/trace_completions.ps1 -ProfilePath ../before -Messages -Cases extras/context/messages.txt -Phase2
pwsh -File scripts/trace_completions.ps1 -ProfilePath ../after -Messages -Cases extras/context/messages.txt
```

The second output field is the key count. In the separate prefix benchmark
below, use `-Phase2` in place of `-DisableCompletion` to isolate this update.
Across 214 comparable continuations the count fell from 672 to 580 (13.7%).
90 improved, 124 stayed equal and two other targets remained unreachable.
First choices matched across all 1,020 prefixes.

## Phase 2 predictive completion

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
