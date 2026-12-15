# Cantonese sentence model sources

* [Tatoeba Cantonese detailed sentence export](https://downloads.tatoeba.org/exports/per_language/yue/yue_sentences_detailed.tsv.bz2), 12 December 2026 snapshot. [Download terms](https://tatoeba.org/en/downloads) and [CC BY 2.0 France](https://creativecommons.org/licenses/by/2.0/fr/). The compressed input SHA-256 is `2e8e74e9bc7bc0704c5f3e124da9bb5a754f827d3a88e3d798b7d8deef143b94`. This rolling URL can change. The builder rejects a different snapshot.
* [Contributor credits](credits.tsv) list all 83 included usernames and their original sentence IDs. To view a source, append its ID to https://tatoeba.org/en/sentences/show/ . This is an adaptation using filtered text, segmentation, token counts and pair scores. No audio or translation pairs are included.
* The fork's `jyut6ping3.chars`, `words` and `lettered` tables supply pronunciations. See the original dictionary headers and license files. The installed Traditional Chinese grammar stays on the host.
* [Vocabulary](vocabulary.txt) and office, location and classifier preferences in the builder are editorial additions. The replay and holdout were written separately from the Tatoeba source. No private messages, installed user dictionaries or proprietary IME data were used.

The compiler reads 20,854 rows. It rejects uncredited items, long entries
and very short normalized strings. It excludes any training line sharing
an exact or single-deletion variant with an evaluation line or an earlier
accepted training line. 7,173 examples remain. Short phrases, individual
words and ordinary word pairs can overlap. Neither synthetic evaluation
set is a sample of real user conversations. The vocabulary was manually
chosen with these everyday topics in mind.
