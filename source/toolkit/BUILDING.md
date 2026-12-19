# Building the UE Smart Radio Toolkit

The Toolkit is a program written in Rust. The workspace has three crates:

| Crate | Contents |
|---|---|
| `radiofind` | Finds UE Smart Radio and Squeezebox Radio units on the local network. |
| `radiolink` | Connects to a radio over SSH, reads its state, installs packages and firmware, backs up and restores. |
| `toolkit` | The window (egui). Builds `UESmartRadioToolkit`. |

## Requirements

- Rust, stable toolchain.
- On Windows: target `x86_64-pc-windows-msvc`, the Microsoft C++ build tools (MSVC linker and Windows SDK).
- On Linux: target `x86_64-unknown-linux-gnu`, a C compiler (gcc or clang) and the usual build essentials. The program is built as a normal GUI application using eframe/egui.

The crate versions are fixed by `Cargo.lock`.

## Build

    cargo build --release -p toolkit

The program is `target/release/UESmartRadioToolkit`.

## Test

    cargo test --release

The tests use no radio and no network.

## Data folder

By default the Toolkit keeps its data in the user's application data directory: on Windows `%APPDATA%\Hieronymus Fox\UE Smart Radio Toolkit`, on Linux `$XDG_DATA_HOME/Hieronymus Fox/UE Smart Radio Toolkit` (falling back to `~/.local/share/Hieronymus Fox/UE Smart Radio Toolkit`). Set `UESR_DATA_DIR` to use a different folder, or place `portable.ini` beside the executable to keep `Data` beside it. The "Change data folder" picker is a native Windows dialog; on Linux there is no native picker—set `UESR_DATA_DIR` or edit `settings.ini` instead.

## Assets

`assets\` holds the pictures compiled into the program. The Lyrion logo belongs to the Lyrion Music Server project.
The radio photograph is a Logitech product photograph.
