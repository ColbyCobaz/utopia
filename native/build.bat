@echo off
rem Turns sand.c into the file the game loads. Close the game first: Windows won't
rem replace a file that's in use.
cd /d "%~dp0"
if not exist bin mkdir bin
"..\..\tools\zig\ziglang\zig.exe" cc -std=c11 -O2 -fno-sanitize=undefined -Wall -Wextra -shared -s -target x86_64-windows-gnu -o bin\sand.windows.x86_64.dll sand.c
if errorlevel 1 (echo Build failed.) else (del bin\sand.lib 2>nul & echo Built bin\sand.windows.x86_64.dll)
