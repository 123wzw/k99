#!/usr/bin/env bash
#
# Build script for Idris2 Space Shooter
# Usage: ./build.sh [due|uno]
#

set -e

TARGET="${1:-due}"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "========================================"
echo "Idris2 Space Shooter Build"
echo "Target: Arduino $TARGET"
echo "========================================"

# Step 1: Compile Idris2 to C
echo ""
echo "[1/4] Compiling Idris2 to C..."
cd "$PROJECT_DIR/idris"

if command -v idris2 &> /dev/null; then
    echo "Typechecking and verifying proofs..."
    idris2 --check Main.idr
    echo "Generating C code..."
    idris2 --codegen C -o spaceshooter Main.idr

    # Copy generated files
    echo "Copying generated C files..."
    mkdir -p "$PROJECT_DIR/idris-generated"

    # Find and copy generated C files
    find build -name "*.c" -o -name "*.h" | while read -r f; do
        cp "$f" "$PROJECT_DIR/idris-generated/"
        echo "  Copied: $(basename "$f")"
    done
else
    echo "WARNING: Idris2 not found, using pre-generated C code"
fi

# Step 2: Generate stub if needed
cd "$PROJECT_DIR"
if [ ! -f "idris-generated/main.c" ]; then
    echo ""
    echo "[1.5/4] Generating Idris2 C stub..."
    python3 scripts/generate_idris_stub.py
fi

# Step 3: Build with PlatformIO
echo ""
echo "[2/4] Building Arduino firmware with PlatformIO..."
pio run -e "$TARGET"

# Step 4: Show size information
echo ""
echo "[3/4] Firmware size:"
if [ "$TARGET" = "due" ]; then
    ls -lh .pio/build/due/firmware.bin || true
    ls -lh .pio/build/due/firmware.elf || true
else
    ls -lh .pio/build/uno/firmware.elf || true
fi

echo ""
echo "[4/4] Build complete!"
echo ""
echo "To upload to board:"
echo "  pio run -e $TARGET -t upload"
echo ""
echo "To monitor serial output:"
echo "  pio device monitor -e $TARGET"
echo ""
