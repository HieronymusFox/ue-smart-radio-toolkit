@echo off
rem build_toolkit.cmd - builds UESmartRadioToolkit.exe from source\toolkit with the release's path maps and compares it with release\UESmartRadioToolkit.exe (a file of the GitHub Release v1.1.1, downloaded into release\)
rem usage: source\build\build_toolkit.cmd [--cache <folder>] [more cargo options, for example --offline]
rem needs: rustc 1.99.0 (commit b940084d7) for x86_64-pc-windows-msvc, the MSVC build tools 14.51.36231
rem (link.exe 14.51.36256, cl.exe 19.51.36256) with the Windows SDK 10.0.26100.0, and Python 3 for the comparison. TOOLKIT.md has the detail.
setlocal

for %%I in ("%~dp0..\..") do set "REPO=%%~fI"
set "BUILD=%~dp0"

rem --cache <folder>: the crates come from <folder>\cargo-home, which fetch_all.py fills, and cargo runs offline
set "ARGS="
:args
if "%~1"=="" goto args_done
if /i "%~1"=="--cache" goto arg_cache
set ARGS=%ARGS% %1
shift
goto args
:arg_cache
set "CARGO_HOME=%~f2\cargo-home"
set "ARGS=%ARGS% --offline"
echo cargo home: %~f2\cargo-home
shift
shift
goto args
:args_done

cd /d "%REPO%\source\toolkit" || exit /b 1
set "WS=%CD%"

rem the pinned compiler (with rustup this selects it; a stand-alone install ignores it)
set "RUSTUP_TOOLCHAIN=1.99.0-x86_64-pc-windows-msvc"
set "WANT=rustc 1.99.0 (b940084d7"
set "GOT="
for /f "delims=" %%V in ('rustc -V 2^>nul') do set "GOT=%%V"
if not "%GOT:~0,23%"=="%WANT%" goto wrong_rust
for /f "delims=" %%S in ('rustc --print sysroot') do set "SYSROOT=%%S"
if defined CARGO_HOME (set "CHOME=%CARGO_HOME%") else (set "CHOME=%USERPROFILE%\.cargo")

set "LINKVER="
for /f "tokens=*" %%L in ('link.exe 2^>nul ^| findstr /c:"Linker Version"') do set "LINKVER=%%L"
if defined LINKVER echo linker on PATH: %LINKVER%
if defined LINKVER echo %LINKVER% | findstr /c:"14.51.36256" >nul || echo warning: the release was linked with link.exe 14.51.36256 of the MSVC build tools 14.51.36231

rem The program records the paths of its source files. Each folder is mapped to the name the release carries:
rem the repository to "project", the workspace to ".", its target folder to "target", the Rust installation to
rem "rust" and the cargo home (the crates.io sources) to "cargo". When several match, the last one listed wins.
set "RUSTFLAGS="
set "CARGO_ENCODED_RUSTFLAGS="
set "CARGO_TARGET_DIR="
set "CARGO_BUILD_TARGET_DIR="
echo building in %WS%
cargo build --release --locked -p toolkit --config "build.rustflags=['--remap-path-prefix=%REPO%=project', '--remap-path-prefix=%WS%=.', '--remap-path-prefix=%WS%\target=target', '--remap-path-prefix=%SYSROOT%=rust', '--remap-path-prefix=%CHOME%=cargo']" %ARGS%
if errorlevel 1 goto build_failed

set "OUT=%WS%\target\release\UESmartRadioToolkit.exe"
set "REL=%REPO%\release\UESmartRadioToolkit.exe"
echo built %OUT%
if not exist "%REL%" goto no_release
python "%BUILD%compare_pe.py" "%OUT%" "%REL%"
exit /b %ERRORLEVEL%

:no_release
echo No release\UESmartRadioToolkit.exe to compare with: download it from https://github.com/HieronymusFox/ue-smart-radio-toolkit/releases/tag/v1.1.1 into %REPO%\release and run this again.
exit /b 0

:wrong_rust
echo This build needs %WANT%; rustc -V gives: %GOT%
exit /b 1

:build_failed
echo cargo failed
exit /b 1
