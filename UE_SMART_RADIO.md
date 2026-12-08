# UE Smart Radio changes

This branch of the UE Smart Radio Toolkit repository holds Standalone Radio by ssbrandsma (https://github.com/ssbrandsma/SBStandalone-Radio) at its tag 0.9.18 (tagged here `standalone-radio-0.9.18`) with the changes made for the toolkit's Standalone Radio Apps package as commits on top. The toolkit itself is on the `main` branch.

It is used with the changed Standalone Base on the branch `standalone-base/ue-smart-radio`. The source handlers and list rows serve the toolkit's other applets (SiriusXM, iHeartRadio, Pandora, LiveOne, AirPlay), which are on the `main` branch; `ondemand_icon.png` is added. The diffs of every change are in `changes/` on the `main` branch.

Text files are committed with LF line ends, as in the author's repository; the copies in the package can differ from them in line ends only.

## Commits on this branch

- Playback: audio priority, underrun recovery, name cache
- Now Playing: per-song tracks and song pictures from Deezer and Apple
- Presets: remember the last station; no custom stations is not an error
- Live Radio menu, source handlers, switch back to Standalone Base
