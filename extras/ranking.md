# Cantonese candidate ranking

This branch replaces the default frequency table for both Jyutping schemas.
It preserves the original vocabulary and Jyutping readings. It changes 6,026
existing weights, adds 179 weights and consolidates two duplicate keys.
A new weight can cover a word already in the dictionary.

## Try it

For an existing installation of this fork, back up the Rime user directory.
Copy `essay-cantonese.txt` and `jyut6ping3.dict.yaml` into it together and
redeploy. The dictionary version change triggers recompilation. For a different
version of Rime Cantonese, use the full matching dictionary and schema set.
Keep your custom files and personal dictionaries. Restore the backup and
redeploy to revert. Optional emoji and reverse-lookup packages are separate.
The lightweight Trime builder also uses this frequency table.

## Method

[Rime Ice](https://github.com/iDvel/rime-ice) curates word weights, and
[Wanxiang](https://amzxyz.github.io/rime-wanxiang/doc/dict_gram) combines
word weights with a grammar model. This version keeps the current Traditional
Chinese grammar configuration. It uses [Jieba](https://github.com/fxsjy/jieba)
word counts for shared vocabulary and [local priorities](../scripts/rank_floors.txt)
for conversation and computing. No Mandarin pronunciation is imported.

OpenCC supplies simplified lookup keys only. A Jieba match requires one
unambiguous existing 2–4 character spelling in the Cantonese words table.
Counts under 100 are skipped. Higher counts set a minimum of twice the count
capped at 1,200. A higher cap of 18,000 displaced 20 Hong Kong targets on
the development set. Editorial weights are preferences, not frequency estimates.
The nonstandard 我地 stays available with reduced weight.

### Rebuild

Use Python 3 from the repository root. Download the pinned
[Jieba dict.txt](https://raw.githubusercontent.com/fxsjy/jieba/67fa2e36e72f69d9134b8a1037b83fbb070b9775/jieba/dict.txt)
([MIT](../LICENSE-jieba)) and
[OpenCC TSCharacters.txt](https://raw.githubusercontent.com/BYVoid/OpenCC/d2d21fda6606efb7b39bcc0225a8d2e567836651/data/dictionary/TSCharacters.txt)
([Apache 2.0](https://github.com/BYVoid/OpenCC/blob/master/LICENSE)).
The generator checks both downloads by SHA-256. Use the unmodified baseline
when lowering or removing priorities.

```sh
git show 7d0ed7b5931fa741c210a501ffae95bbdd069081:essay-cantonese.txt > original.txt
python3 scripts/rank_words.py original.txt dict.txt TSCharacters.txt rebuilt.txt
git diff --no-index --ignore-space-at-eol essay-cantonese.txt rebuilt.txt
```

## Evaluation

First-candidate matches on Weasel 0.17.4 with separate clean user directories,
the same shared data, and the same untoned input. The target is a preference
among homophones, not a guarantee about real typing. No personal data was used.

| Sample | Before | After |
| --- | ---: | ---: |
| [Hand-picked inputs](ranking-cases.txt) | 124/148 | 144/148 |
| Cifu development | 718/750 | 718/750 |
| Rime Ice development | 445/750 | 553/750 |
| Cifu additional | 847/1000 | 857/1000 |
| Rime Ice additional | 465/1000 | 668/1000 |

External targets were selected from existing entries with one untoned reading
and at least one competing spelling. For each pass we took the highest-scoring
remaining words per input, first by the sum of adult spoken and written rates
in [Cifu](https://github.com/gwinterstein/Cifu/blob/896ba8c84dddc43071cf3060ad05251b414a867e/Lexicon/Cifu-v1.txt),
then by the maximum matching [Rime Ice base weight](https://github.com/iDvel/rime-ice/blob/a324536f15d62f0f46315c4ee93f58d01d294342/cn_dicts/base.dict.yaml).
Inputs were unique across groups. The two additional sets were selected after tuning.
These dictionaries supply evaluation targets only. The developer sample
includes phrases deliberately tuned here. All 148 hand-picked targets appeared
in the first five. Examples of trade-offs include 訊息 before 信息, 港鐵 before
鋼鐵, and 天皇 before 天王. Personal history and different language models can
change the order.
