# Building the UE Smart Radio Toolkit

The Toolkit is a Windows program written in Rust. The workspace has three crates:

| Crate | Contents |
|---|---|
| `radiofind` | Finds UE Smart Radio and Squeezebox Radio units on the local network. |
| `radiolink` | Connects to a radio over SSH, reads its state, installs packages and firmware, backs up and restores. |
| `toolkit` | The window (egui). Builds `UESmartRadioToolkit.exe`. |

## Requirements

- Windows 10 or later, x86-64.
- Rust, stable toolchain, target `x86_64-pc-windows-msvc`.
- The Microsoft C++ build tools (MSVC linker and Windows SDK).

The crate versions are fixed by `Cargo.lock`.

## Build

    cargo build --release -p toolkit

The program is `target\release\UESmartRadioToolkit.exe`.

## Test

    cargo test --release

The tests use no radio and no network.

## Assets

`assets\` holds the pictures compiled into the program. The Lyrion logo belongs to the Lyrion Music Server project.
The radio photograph is a Logitech product photograph.
