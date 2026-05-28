@echo off
REM ========================================
REM Idris2 Space Shooter - Windows Build Script
REM Usage: build.bat [due|uno]
REM ========================================

setlocal enabledelayedexpansion

set TARGET=%1
if "%TARGET%"=="" set TARGET=due

echo ========================================
echo Idris2 Space Shooter Build
echo Target: Arduino %TARGET%
echo ========================================

cd /d "%~dp0"

REM Step 1: Compile Idris2 to C
echo.
echo [1/4] Compiling Idris2 to C...
cd idris

where idris2 >nul 2>nul
if %errorlevel%==0 (
    echo Typechecking and verifying proofs...
    idris2 --check Main.idr
    if errorlevel 1 (
        echo ERROR: Typechecking failed
        exit /b 1
    )
    echo Generating C code...
    idris2 --codegen C -o spaceshooter Main.idr
    if errorlevel 1 (
        echo ERROR: Code generation failed
        exit /b 1
    )

    REM Copy generated files
    echo Copying generated C files...
    if not exist "..\idris-generated" mkdir "..\idris-generated"

    for /r build %%f in (*.c *.h) do (
        copy /y "%%f" "..\idris-generated\" >nul
        echo   Copied: %%~nxf
    )
) else (
    echo WARNING: Idris2 not found, using pre-generated C code
)

cd ..

REM Step 2: Generate stub if needed
if not exist "idris-generated\main.c" (
    echo.
    echo [1.5/4] Generating Idris2 C stub...
    python scripts\generate_idris_stub.py
)

REM Step 3: Build with PlatformIO
echo.
echo [2/4] Building Arduino firmware with PlatformIO...
pio run -e %TARGET%
if errorlevel 1 (
    echo ERROR: PlatformIO build failed
    exit /b 1
)

REM Step 4: Show size information
echo.
echo [3/4] Firmware size:
if "%TARGET%"=="due" (
    dir /b /s ".pio\build\due\firmware.bin" 2>nul
    dir /b /s ".pio\build\due\firmware.elf" 2>nul
) else (
    dir /b /s ".pio\build\uno\firmware.elf" 2>nul
)

echo.
echo [4/4] Build complete!
echo.
echo To upload to board:
echo   pio run -e %TARGET% -t upload
echo.
echo To monitor serial output:
echo   pio device monitor -e %TARGET%
echo.

endlocal
