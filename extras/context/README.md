# Cantonese context suggestions · 粵拼聯想

This optional Weasel add-on uses your last Rime selection to choose among
candidates for the letters you type next. It runs offline. It reads only
the latest commit from Rime's in-memory history and never saves or sends it.
It cannot see the surrounding document. After cursor movement, the last
selection may be unrelated to the current sentence.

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
when the schema loads. To uninstall, remove the added patch entries and
the two Lua modules, then redeploy.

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
weighted at least 500 in the Cantonese frequency table. It matches the whole
previous selection and the untoned spelling of the remaining one or two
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

## Testing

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
