# Cantonese sentence decoder · 0.4.0 trial

Use [the Windows guide](INSTALL.md) for the combined build. 粵句開 enables a
second decoder inside the ordinary script translation filter. The switch
defaults to off. It uses the current composition alone. It does not inspect
documents, committed history or preference files.

The decoder looks for an exact segmentation of 9–64 plain letters into
known syllable sequences. It scores words and adjacent word pairs, keeping
the best path per final word at each byte boundary. The vocabulary contains
1,264 spelling keys with up to four word alternatives per key. Editorial
compound weights favor multi-syllable words. The model requires multiple
tokens, a winning final state, contextual evidence or a lettered word,
and overlap with the native result. The first native candidate must be
a full-span sentence. Otherwise native results remain in place. A proposed
sentence is marked 粵句 and selectable with 1. The original is still
available below it. Tones, reverse lookup, incomplete spans and learned
phrase candidates bypass the decoder.

## Testing

Each row is a domain, target and untoned syllables. Lettered words use
their phonetic Cantonese readings, e.g. `ji meu` for email. This does not
test typing raw English inside Jyutping. Replay joins the syllables, types
every letter in a clean session and reads the first 40 candidates.
Character error rate is total Levenshtein distance divided by reference
Unicode code points, including individual Latin letters. Edit counts are
minimum character corrections, not observed correction keystrokes.
The 36 development prompts guided tuning. The additional 12 were fixed
before training and scored after the model was frozen. Both sets are small
and synthetic. They share vocabulary and topics.

| Development set | Phase 3 | Phase 4 enabled |
| --- | ---: | ---: |
| Chat | 3/12 | 12/12 |
| Workplace | 6/12 | 11/12 |
| Mixed | 3/12 | 9/12 |
| Character edits | 59/249 | 9/249 |

Native grammar with context off, Phase 3 and the disabled Phase 4 build
had identical development menus. Enabling the decoder gained 20 exact
results and lost none. The trial still made errors with homophones,
Hong Kong variants and loanwords.

| Development replay | Phase 3 | Disabled | Enabled |
| --- | ---: | ---: | ---: |
| Median per letter, ms | 8.82 | 8.83 | 9.48 |
| p95 per letter, ms | 23.22 | 24.73 | 24.43 |
| Peak process memory, MiB | 202.7 | 202.9 | 204.0 |

Timings include key processing and first candidate retrieval. The first
session and schema selection took 283 ms in Phase 3 and 327 ms with the
decoder enabled. Setup excludes dictionary compilation. Memory includes
the PowerShell host. Runs are indicative and vary with machine load.
The model file is 191,488 bytes. The test used Weasel 0.17.4 on Windows
with the host grammar zh-hant-t-essay-bgw.gram, SHA-256
`574C99D100F422766C433C601ED6EFD642E881D69A30DF9FFFB6F1695BE550E3`.
The optional Cantonese emoji package was absent.

## Package checks

The separate 12-case replay improved from 4/12 to 11/12 with no lost
first choices. Chat rose from 2/4 to 4/4, work from 1/4 to 4/4 and mixed
from 1/4 to 3/4. Edits fell from 33/98 to 1/98. The remaining discrepancy
was 俾 for 畀. The disabled switch and a missing model separately restored
the complete baseline menus on this sample.

A fresh deployment and an upgrade preserving existing menu and spelling
settings returned identical menus. Running the two full dictionary builds
at once was resource intensive (up to 679 MiB peak per test host and
101 ms p95 in the initial replay). A separate warm run on the packaged
profile took 10.65/32.82 ms median/p95 enabled and 11.91/39.53 ms disabled.
The Phase 3 reference took 10.08/31.39 ms. The samples are too short to
infer a speed advantage. The model stays opt-in pending broader testing.

Verified 1 and 2 commit the new and native choices respectively for
`ngotingjatsoengheoisikfaan`. Also checked F6, a one-letter continuation,
`ngdj`, `xpd`, `xpn` and `coxxhaaxx` with the merged patch.
A separate restored directory matched the four original synthetic fixture
files byte-for-byte and preserved new user dictionaries. No live user
profile was installed or changed.

## Reproduce

See [sources and credits](SOURCES.md). The compiled model is included.
To rebuild with the pinned compressed export, run
`python3 scripts/build_sentence.py PATH_TO_EXPORT`. Use Python 3.10+
and 64-bit PowerShell 7. Run from the repository root with new profile paths.

```powershell
pwsh -File scripts/trace_completions.ps1 -ProfilePath ../off -Sentences off > off.txt
pwsh -File scripts/trace_completions.ps1 -ProfilePath ../on -Sentences on > on.txt
python scripts/score_sentences.py extras/sentences/replay.txt off.txt on.txt
python scripts/package_trial.py Cantonese-Weasel-0.4.0.zip
```

Use `-Sentences grammar` for native context ranking and
`-Cases extras/sentences/holdout.txt` for the separate sample, updating
the scorer path too. Use disposable profiles only.
