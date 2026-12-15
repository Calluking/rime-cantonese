# Cantonese for Weasel · 0.4.0 RC2

Tested on 64-bit Windows with Weasel 0.17.4 and its Lua plugin. Use the
standard shared Weasel data, including zh-hant-t-essay-bgw.gram. This
archive combines the fork's dictionary and symbol fixes, ranked vocabulary,
context, completion, personal preferences and sentence decoder. Only
the files under **profile** belong in your Rime user folder. MANIFEST.sha256
lists every shipped file except the manifest itself, with its SHA-256.

## Install

1. Open 小狼毫 → 用户文件夹. Exit the Weasel service. Back up the entire
   folder outside it, including any custom YAML and personal dictionaries.
   Keep the backup private. Record which files in the manifest already exist.
2. Copy the dictionary, schema, symbols, essay, opencc and lua files from
   profile into the corresponding locations. Merge directories and retain
   unrelated files. Review local edits before replacing matching files.
3. Use profile/jyut6ping3.custom.yaml only for a new setup. If one already
   exists, merge the entries under your single patch key. Append missing
   switches to your existing switches/+ list. Keep one copy of each module.
   The sample combines F6, the stroke alias and context. If other processors
   already occupy these insertion points, preserve them at distinct indices.
4. If 粵語拼音 is missing from the schema selector, add jyut6ping3 via
   Weasel's scheme settings. Keep all other enabled schemas. Restart the
   service and redeploy (重新部署). Select 粵語拼音.
5. In the Rime menu enable **粵句開** for the experimental decoder. Type
   **ngotingjatsoengheoisikfaan** and look for 我聽日想去食飯. Switch to
   粵句關 for native sentences. Personal learning is separately opt-in via
   個人開. Context and completion start on. Select 返 then type u for 屋企.
   Also try ngdj, explicit tones, English switching and cursor movement.

For the ZIP, the optional Cantonese emoji package is separate. Without it, Weasel may
report a missing emoji_cantonese.json. Leave emoji off. The stroke alias
needs the standard stroke dictionary. Extra reverse lookup schemas depend
on their corresponding Weasel packages.

## Roll back

First try disabling just the relevant switch. To remove the trial, quit
Weasel, retain a fresh backup, then restore the previous versions of the
profile files in the manifest. Remove only newly introduced files you can
identify from that list. Restore your previous custom patch or undo the
merged entries. Preserve later edits, userdb directories, sync settings
and private preference records. Restart Weasel and redeploy. Use the
separate reset script only if you want to erase the new preferences.

See extras/context/README.md for all controls and the preference reset.
See extras/sentences/SOURCES.md and credits.tsv for model attribution.
