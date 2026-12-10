#!/usr/bin/env python3
"""
Build script for Escape from Kavkasia APK
Requires Godot 4.x with Android export templates installed
"""

import subprocess
import sys
import os
from pathlib import Path

PROJECT_DIR = Path(__file__).parent
GODOT_CMD = "godot"  # or "godot4" depending on installation

def check_godot():
    """Check if Godot is available"""
    try:
        result = subprocess.run([GODOT_CMD, "--version"], capture_output=True, text=True)
        if result.returncode == 0:
            print(f"Found Godot: {result.stdout.strip()}")
            return True
    except FileNotFoundError:
        pass

    # Try common Windows paths
    common_paths = [
        r"C:\Program Files\Godot\Godot_v4.2.2-stable_win64.exe",
        r"C:\Program Files\Godot\Godot_v4.3-stable_win64.exe",
        r"C:\Godot\Godot_v4.2.2-stable_win64.exe",
        os.path.expanduser(r"~\AppData\Local\Programs\Godot\Godot_v4.2.2-stable_win64.exe"),
    ]

    for path in common_paths:
        if os.path.exists(path):
            print(f"Found Godot at: {path}")
            return path

    print("Godot not found. Please install Godot 4.x and ensure it's in PATH or update GODOT_CMD")
    return False

def check_export_templates(godot_path):
    """Check if Android export templates are installed"""
    try:
        result = subprocess.run([godot_path, "--headless", "--export", "Android"], capture_output=True, text=True, timeout=30)
        if "export template" in result.stderr.lower() or "template" in result.stderr.lower():
            print("Android export templates may not be installed")
            print("Install via: Godot Editor -> Editor -> Manage Export Templates -> Download")
            return False
        return True
    except subprocess.TimeoutExpired:
        return True  # Might just be slow
    except Exception as e:
        print(f"Error checking templates: {e}")
        return False

def build_apk(godot_path, configuration="release"):
    """Build the APK"""
    print(f"Building APK ({configuration})...")

    cmd = [
        godot_path,
        "--headless",
        "--export-release" if configuration == "release" else "--export-debug",
        "Android",
        str(PROJECT_DIR / "builds" / "EscapeFromKavkasia.apk")
    ]

    print(f"Running: {' '.join(cmd)}")

    try:
        result = subprocess.run(cmd, cwd=PROJECT_DIR, capture_output=True, text=True, timeout=300)
        if result.returncode == 0:
            print("Build successful!")
            apk_path = PROJECT_DIR / "builds" / "EscapeFromKavkasia.apk"
            if apk_path.exists():
                size_mb = apk_path.stat().st_size / (1024 * 1024)
                print(f"APK created: {apk_path} ({size_mb:.1f} MB)")
            return True
        else:
            print("Build failed!")
            print("STDOUT:", result.stdout)
            print("STDERR:", result.stderr)
            return False
    except subprocess.TimeoutExpired:
        print("Build timed out (5 minutes)")
        return False
    except Exception as e:
        print(f"Build error: {e}")
        return False

def main():
    print("=" * 50)
    print("Escape from Kavkasia - APK Builder")
    print("=" * 50)

    godot = check_godot()
    if not godot:
        sys.exit(1)

    if isinstance(godot, str) and godot.endswith(".exe"):
        godot_path = godot
    else:
        godot_path = GODOT_CMD

    # Create builds directory
    (PROJECT_DIR / "builds").mkdir(exist_ok=True)

    # Check templates
    check_export_templates(godot_path)

    # Build
    config = "release" if len(sys.argv) < 2 or sys.argv[1] != "debug" else "debug"
    success = build_apk(godot_path, config)

    if success:
        print("\n✓ APK build complete!")
        print("Install on device: adb install builds/EscapeFromKavkasia.apk")
    else:
        print("\n✗ APK build failed")
        sys.exit(1)

if __name__ == "__main__":
    main()