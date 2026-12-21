<!-- TOOLKIT.md: how to rebuild UESmartRadioToolkit.exe from source/toolkit and compare it with the released file -->
# The Toolkit: UESmartRadioToolkit.exe

`build_toolkit.cmd` in this folder builds the Windows program `UESmartRadioToolkit.exe` from the Rust workspace in
`source/toolkit` and compares it with `release/UESmartRadioToolkit.exe`. Built with the tools below, the two files are
equal in every byte except the fields the linker writes anew on every link (see Comparison).

The released `UESmartRadioToolkit.exe` is a file of the GitHub Release v1.1.1
(https://github.com/HieronymusFox/ue-smart-radio-toolkit/releases/tag/v1.1.1); download it into `release/` before the
build, or the script builds and says where to get it instead of comparing.

## Tools

| Tool | Version | Where to get it |
|---|---|---|
| Rust, target `x86_64-pc-windows-msvc` | rustc 1.99.0, commit `b940084d7eb6a299eb4bfeb8e34901bc051e7ac4`; cargo 1.99.0 | With rustup: `rustup toolchain install 1.99.0-x86_64-pc-windows-msvc`. Without rustup: the stand-alone installer https://static.rust-lang.org/dist/rust-1.99.0-x86_64-pc-windows-msvc.msi (listed at https://forge.rust-lang.org/infra/other-installation-methods.html) |
| MSVC build tools, x64 host and target | toolset 14.51.36231: `link.exe` 14.51.36256.0, `cl.exe` 19.51.36256 | Build Tools for Visual Studio, https://visualstudio.microsoft.com/downloads/ : in the Visual Studio Installer, Individual components, the MSVC x64/x86 build tools of version 14.51.36231. The linker links the program; the C compiler builds the C code of crates that have some |
| Windows SDK | 10.0.26100.0 | The same installer, Individual components, Windows 11 SDK (10.0.26100.0) |
| Python | 3.8 or later | https://www.python.org/downloads/ (only for the comparison) |

The crates come from crates.io at the versions fixed in `source/toolkit/Cargo.lock`. The first build downloads them
into the cargo home; later builds can run with `--offline`. With `--cache <folder>` the script uses
`<folder>\cargo-home` as the cargo home and runs offline; `fetch_all.py --cache <folder>` fills it with
`cargo fetch --locked`.

## Command

From a command prompt in which `rustc`, `cargo` and the MSVC linker are found (for example the "x64 Native Tools
Command Prompt" of the Build Tools above):

    source\build\build_toolkit.cmd

Options after the script name are passed to `cargo build`, for example `--offline`. The script:

1. checks that `rustc -V` reports 1.99.0 with commit `b940084d7` (with rustup it selects that toolchain itself) and
   prints the linker's version when `link.exe` is on the PATH;
2. runs `cargo build --release --locked -p toolkit` in `source/toolkit`, with these path maps given to the compiler
   (`--remap-path-prefix`):

   | Folder | Written in the program as |
   |---|---|
   | the repository | `project` |
   | `source/toolkit` | `.` |
   | `source/toolkit/target` | `target` |
   | the Rust installation (`rustc --print sysroot`) | `rust` |
   | the cargo home (`CARGO_HOME`, or `%USERPROFILE%\.cargo`) | `cargo` |

   The program carries the paths of its source files in its error messages; with these maps they are the same as in
   the released file wherever the repository and the tools are installed;
3. compares `source/toolkit/target/release/UESmartRadioToolkit.exe` with `release/UESmartRadioToolkit.exe` using
   `compare_pe.py`.

The script clears `RUSTFLAGS`, `CARGO_ENCODED_RUSTFLAGS` and `CARGO_TARGET_DIR`. The cargo configuration of the
computer must not add other compiler flags (`build.rustflags` or `target.x86_64-pc-windows-msvc.rustflags`). The
paths of the repository, the Rust installation and the cargo home must not contain a single quote.

## Comparison

    python source\build\compare_pe.py <built UESmartRadioToolkit.exe> release\UESmartRadioToolkit.exe

`compare_pe.py` reads the PE headers of both files and ignores only these fields:

- the time stamp in the COFF file header;
- the time stamp of each debug directory entry;
- the GUID and age of the CodeView record (the identity of the program database, `UESmartRadioToolkit.pdb`).

The MSVC linker writes a new time and a new program database identity on every link, so these fields differ between
any two builds. Every other byte must be equal. The script prints `MATCH-EXCEPT-LINKER-STAMP` and exits 0, or prints
`DIFFERENT` with the offsets and sections of the differing bytes and exits 1.
