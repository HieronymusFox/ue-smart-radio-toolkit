# UE Smart Radio changes

This branch of the UE Smart Radio Toolkit repository holds Standalone Base by ssbrandsma (https://github.com/ssbrandsma/SBStandalone-Base) at its tag 0.7.0 (commit 0a4b50e, tagged here `standalone-base-0.7.0`) with the changes made for the toolkit's Standalone Radio Apps package as commits on top. The toolkit itself is on the `main` branch.

The branch `standalone-base/ue-smart-radio-sbbase` holds the changes to `sbbase`, on top of the author's commit da486b8 (Release Standalone Base 0.7.2, tagged here `standalone-base-0.7.2-da486b8`); the package's `sbbase` is built from that tree. The package's `sbproxy`, `sbwebserver` and `svgpngrenderer` are built from this branch.

On the `main` branch: the changed libjpeg-turbo 3.2.0 `src/jdcoefct.c` that `svgpngrenderer` is built with (`source/apps/standalone-base-native/src_libjpeg/`), the build steps (`source/build/BASE.md`) and the diffs of every change (`changes/`). The author's build scripts are not changed; the toolkit's build adds `native/sbproxy/armv5_sync.c` to the `sbproxy` link line.

Text files are committed with LF line ends, as in the author's repository; the copies in the package can differ from them in line ends only.

## Commits on this branch

- sbwebserver: update Mongoose from 7.17 to 7.24
- sbwebserver: remembered browsers, picture cache pools, fewer flash writes
- Write the HTTP request trace only when asked for
- sbproxy: HLS discontinuities, live resume, memory and connection limits
- svgpngrenderer: decode large JPEGs at a reduced scale under a smaller memory cap
- Applet: start services without waiting and keep the interface responsive
- Artwork: pass small pictures through and retry refused renders
- Applet: font filter, Settings entry and alarm fallback
- Storage: boot guard, firmware file binds and rebase after a firmware update
- Web interface: Remember this browser, radio picture
- Switch off the author's update functions
- Storage: find the apps partition by its name
- Storage: Make the apps partition smaller when there is less space
- Alarm: Fade In up to the set volume, the station after Snooze

## Commit on ue-smart-radio-sbbase

- sbbase: heap receive buffers, output queue limit, quieter logging
