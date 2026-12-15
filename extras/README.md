# Cantonese fork setup

The regular schema includes the dictionary and symbol fixes. Redeploy after updating
the files in your Rime user directory. Existing user history can affect ordering.

| Input | Expected candidate or behavior |
| --- | --- |
| gauap | 9up |
| hepmheppi / hepmheppiaa | Hap唔Happy / Hap唔Happy呀 |
| kammansensi | common-sense with the same ending as sense |
| sihaa / zinghaa / zouhaa / tiuhaa | 試下 / 整下 / 做下 / 跳下 with haa5 |
| coxxhaaxx / coxxhaaqq | 坐下 with either reading |
| /tones / /jyutping | Tone marks / IPA characters |

## Optional desktop patches

[Enable offline Cantonese context suggestions](context/README.md) to use up to three recent selections when ranking the next word.

Back up any existing custom files. Merge the individual keys under a single
`patch:` if a file already exists or you want both patches. Redeploy afterwards.
Remove the added keys and redeploy to undo.

* **Stroke lookup** requires librime-lua with module loading. Copy the contents
  of [stroke](stroke/) into the user directory, keeping the lua subdirectory.
  Type xpd and xpn. Both should offer 人 and 入. Only a lowercase d at the end
  of an x-prefixed stroke sequence becomes n. Ordinary input like dung is unchanged.
* **Squirrel** users can put the two [macOS presets](macos/) in
  `~/Library/Rime/`. The Squirrel file selects a light style based on
  [Henry Chan's example](https://github.com/rime/rime-cantonese/issues/217).
  The other file sets ten candidates per page and 中 / ABC. Check font availability
  and light mode on the Mac. The style applies across Squirrel schemas.

## Trime fallback for Android

From the repository root, use Python 3 with PyYAML installed. Choose a new output path.

```sh
python3 scripts/build_trime.py trime.zip
```

Extract the two YAML files and essay-cantonese.txt together into Trime's active
Rime user directory, backing up any existing essay file. In Trime's schema
selector enable **粵語拼音（輕量版）** and redeploy. If managing default.custom.yaml
manually, append `- schema: jyut6ping3_mobile` to your existing schema_list.
Try neihou and sihaa. If the raw schema ID appears, check the deployment log
for the first file or compilation error and confirm the files are not nested.

This separate schema offers traditional Cantonese typing without reverse lookups,
OpenCC, emoji, symbol shortcuts or grammar packages. It was compiled with
Weasel's librime. Android device behavior still needs verification. Keep your
regular schema installed if you use its additional features.

## Dictionary maintenance

```sh
python3 scripts/check_tables.py
python3 scripts/review_tables.py review.csv
```

The first command reads the main dictionary and its imports. It checks required
examples, malformed and duplicate rows within each table, and local syllables.
Generated character and word readings rely on upstream for phonology. The two
existing repeated phrases 叻晒 and 夠晒 and legacy loan spellings are tolerated.

The second command creates a review CSV and leaves the installed tables untouched.
Filter by source and review status. Verify readings for uncoded phrases, check
place names individually, and preserve mixed-language spellings. The CSV is
for review only. After an entry is accepted upstream and regenerated locally,
compare readings before removing any local entry. See the
[upstream discussion](https://github.com/rime/rime-cantonese/issues/167).
