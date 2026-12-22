#!/bin/bash
set -e; cd "$(dirname "$0")"; mkdir -p build; X=x86_64-w64-mingw32
$X-windres -c 65001 res/app.rc -O coff -o build/res.o -Ires
F="-std=c++20 -Os -municode -mwindows -static -s -D_WIN32_WINNT=0x0A00 -DNTDDI_VERSION=0x0A000007 -DUNICODE -D_UNICODE -ffunction-sections -fdata-sections -Wl,--gc-sections -Wall -Wno-unknown-pragmas -Wno-cast-function-type -Wno-misleading-indentation -Wno-missing-field-initializers"
L="-lole32 -loleaut32 -luuid -lshlwapi -lshell32 -lgdi32 -ldwmapi -lwindowscodecs -lwinhttp -lbcrypt -lpowrprof -ladvapi32 -lversion -lcrypt32"
$X-g++-posix $F src/main.cpp build/res.o -o build/Typt.exe $L
[ "$1" = test ] && $X-g++-posix $F -DTYPT_TESTS src/main.cpp build/res.o -o build/tests.exe $L -Wno-unused-function || true
ls -la build/*.exe
