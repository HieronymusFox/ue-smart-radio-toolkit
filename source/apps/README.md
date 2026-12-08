# Source of Standalone Radio Apps

| Folder | Contents |
|---|---|
| `package/` | The package as released, without the compiled programs: the installer (`install.sh`), the Toolkit description (`package.ini`, `state.sh`), `VERSION`, and `payload/` with every script, applet (Lua), web file and picture installed on the radio. |
| `helpers/sxmrelay/` | SiriusXM helper (C). |
| `helpers/pdrelay/` | Pandora helper (C). |
| `helpers/lorelay/` | LiveOne helper (C). |
| `helpers/screlay/` | SoundCloud helper (C). |
| `helpers/bcrelay/` | Bandcamp helper (C). |
| `helpers/airplay/` | AirPlay 1 audio receiver (C), built with libraop. |
| `standalone-base-native/` | The modified source files of the Standalone Base native programs. The build replaces the corresponding files of the author's release with these files. |

Each helper folder and `standalone-base-native/` has a `BUILDING.md`. The programs are built for the radio's
processor (ARMv5, `arm926ej-s`) and linked statically.

The applets under `package/payload/` include modified files of Standalone Base 0.7.0 and Standalone Radio 0.9.18. The
unmodified sources are linked in `upstream/` at the top of the repository, and the diffs are in `changes/`.
