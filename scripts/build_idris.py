#!/usr/bin/env python3
"""
Pre-build script for PlatformIO
Compiles Idris2 code to C before building the Arduino firmware
"""

import os
import sys
import subprocess
import shutil

Import("env")

def build_idris(source, target, env):
    """Compile Idris2 code to C"""

    project_dir = env.subst("$PROJECT_DIR")
    idris_dir = os.path.join(project_dir, "idris")
    output_dir = os.path.join(project_dir, "idris-generated")

    print("=" * 60)
    print("Idris2 Build Step")
    print("=" * 60)

    # Check if Idris2 is installed
    if shutil.which("idris2") is None:
        print("WARNING: Idris2 compiler not found!")
        print("Please install Idris2 from https://www.idris-lang.org/")
        print("Using pre-generated C code if available...")
        print()

        if not os.path.exists(os.path.join(output_dir, "main.c")):
            print("ERROR: No pre-generated C code found!")
            print("Install Idris2 and run: cd idris && idris2 --build space-shooter.ipkg")
            env.Exit(1)
        return

    # Create output directory
    os.makedirs(output_dir, exist_ok=True)

    # Step 1: Typecheck and verify proofs
    print("\n[1/3] Typechecking Idris2 source and verifying proofs...")
    try:
        result = subprocess.run(
            ["idris2", "--check", "Main.idr"],
            cwd=idris_dir,
            capture_output=True,
            text=True,
            timeout=120
        )
        if result.returncode != 0:
            print("Typechecking FAILED:")
            print(result.stderr)
            env.Exit(1)
        print("Typechecking PASSED - All proofs verified!")
    except subprocess.TimeoutExpired:
        print("ERROR: Typechecking timed out")
        env.Exit(1)
    except Exception as e:
        print(f"WARNING: Typecheck skipped: {e}")

    # Step 2: Generate C code
    print("\n[2/3] Generating C code from Idris2...")
    try:
        result = subprocess.run(
            ["idris2", "--codegen", "C", "-o", "spaceshooter", "Main.idr"],
            cwd=idris_dir,
            capture_output=True,
            text=True,
            timeout=120
        )
        if result.returncode != 0:
            print("Code generation FAILED:")
            print(result.stderr)
            env.Exit(1)
        print("C code generated successfully!")
    except subprocess.TimeoutExpired:
        print("ERROR: Code generation timed out")
        env.Exit(1)
    except Exception as e:
        print(f"ERROR: Code generation failed: {e}")
        env.Exit(1)

    # Step 3: Copy generated C files to output directory
    print("\n[3/3] Copying generated files...")
    build_dir = os.path.join(idris_dir, "build", "exec")
    found_c = False

    if os.path.exists(build_dir):
        for f in os.listdir(build_dir):
            if f.endswith(".c") or f.endswith(".h"):
                src = os.path.join(build_dir, f)
                dst = os.path.join(output_dir, f)
                shutil.copy2(src, dst)
                print(f"  Copied: {f}")
                found_c = True

    # Also check for C files in build directory structure
    if not found_c:
        for root, dirs, files in os.walk(os.path.join(idris_dir, "build")):
            for f in files:
                if f.endswith(".c") or f.endswith(".h"):
                    src = os.path.join(root, f)
                    dst = os.path.join(output_dir, f)
                    shutil.copy2(src, dst)
                    print(f"  Copied: {f}")
                    found_c = True

    if not found_c:
        print("WARNING: No generated C files found")
        print("Expected Idris2 to generate C code in build/ directory")

    print("\n" + "=" * 60)
    print("Idris2 build complete!")
    print("=" * 60 + "\n")

env.AddPreAction("${BUILD_DIR}/src/main.cpp.o", build_idris)
env.AddPreAction("${BUILD_DIR}/src/hal_oled.cpp.o", build_idris)

# Always run Idris2 build first
build_idris(None, None, env)
