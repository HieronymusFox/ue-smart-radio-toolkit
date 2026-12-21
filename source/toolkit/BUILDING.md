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

The program is `target\release\UESmartRadioToolkit.exe` on Windows and `target/release/UESmartRadioToolkit` on Linux.

## Test

    cargo test --release

The tests use no radio and no network.

## Data folder

By default the Toolkit keeps its data in the user's application data directory: on Windows `%APPDATA%\Hieronymus Fox\UE Smart Radio Toolkit`, on Linux `$XDG_DATA_HOME/Hieronymus Fox/UE Smart Radio Toolkit` (falling back to `~/.local/share/Hieronymus Fox/UE Smart Radio Toolkit`). Set `UESR_DATA_DIR` to use a different folder, or place `portable.ini` beside the executable to keep `Data` beside it.

"Change" in the Data Folder window opens the system's folder window. On Linux that window comes from `zenity` or `kdialog`; when neither is installed, set `UESR_DATA_DIR` or name the folder in `settings.ini`.

## Running on Linux

The window opens through Wayland or X11, with the libraries the desktop has. Through X11 it needs `libxkbcommon-x11` (on Ubuntu the package `libxkbcommon-x11-0`); without it the program stops with "Library libxkbcommon-x11.so could not be loaded".

## Search on Linux

Search reads the neighbors' hardware addresses from `/proc/net/arp` and asks the radios on the network that reaches the internet. A radio on another network of the PC is added by its address.

## Assets

`assets\` holds the pictures compiled into the program. The Lyrion logo belongs to the Lyrion Music Server project.
The radio photograph is a Logitech product photograph.
