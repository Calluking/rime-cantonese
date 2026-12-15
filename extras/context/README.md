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
2. Copy the two files in this folder's `lua` directory into the user
   folder's `lua` directory. Keep any other Lua modules.
3. Copy `jyut6ping3.custom.yaml` beside that directory. If the file already
   exists, merge the entries into the existing `patch:`. If you already have
   a `switches/+` list, append the switch to it. Keep just one copy of each key.
4. Redeploy (重新部署) and choose 粵語拼音. Requires librime-lua with module
   loading. Tested with Weasel 0.17.4 and the ranked Cantonese dictionary.

Use the Rime menu to switch between 聯想開 and 聯想關. It defaults to on
when the schema loads. Choose 多詞 for up to three selections or 單詞 for
only the last selection. If upgrading from the previous version, update the
Lua filter and add the new no_multi_context switch under the existing
switches/+ list. To uninstall, remove the added patch entries and
the two Lua modules, then redeploy.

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
The feature reorders existing options. It never inserts a word on its own.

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
