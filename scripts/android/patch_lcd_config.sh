#!/usr/bin/env bash
# Patches the AVD config.ini with explicit tablet dimensions (Redmi-Pad-2-like
# 1280x800 landscape @ 240dpi) - used ONLY when the wanted device profile
# (e.g. pixel_tablet) is missing from `avdmanager list device` on the runner.
# The workflow never falls back to a phone profile (pixel_6): with an empty
# profile input the emulator-runner action creates the AVD with default
# hardware, and this script rewrites the LCD entries before the emulator boots.
# Runs as the action's pre-emulator-launch-script (after AVD creation, before
# launch). No-op when LCD_PATCH is not "true".
set -euo pipefail

if [ "${LCD_PATCH:-false}" != "true" ]; then
  echo "LCD patch not needed: the wanted device profile is available on this runner."
  exit 0
fi

AVD_HOME="${ANDROID_AVD_HOME:-$HOME/.android/avd}"
AVD_DIR="$AVD_HOME/test.avd"
CFG="$AVD_DIR/config.ini"

if [ ! -f "$CFG" ]; then
  echo "::error::AVD config.ini not found at $CFG (avd-name 'test' was not created?)"
  exit 1
fi

echo "--- config.ini hw.lcd entries BEFORE patch ---"
grep -E '^hw\.lcd\.' "$CFG" || echo "(none)"

# Remove any existing LCD/orientation entries first, then write the explicit
# dimensions (idempotent: a second run never appends duplicates).
sed -i '/^hw\.lcd\./d;/^hw\.initialOrientation=/d' "$CFG"
{
  echo "hw.lcd.width=1280"
  echo "hw.lcd.height=800"
  echo "hw.lcd.density=240"
  echo "hw.initialOrientation=landscape"
} >> "$CFG"

echo "--- config.ini hw.lcd entries AFTER patch ---"
grep -E '^hw\.lcd\.|^hw\.initialOrientation' "$CFG"
echo "Tablet dimensions patched: 1280x800 @ 240dpi landscape (no pixel_6 fallback)."
# The config alone does not guarantee a landscape runtime: after boot,
# scripts/android/run_agent.sh locks the rotation with
#   adb shell settings put system accelerometer_rotation 0
#   adb shell settings put system user_rotation 1
# so the Navigation Rail and Master-Detail layout are audited at 1280x800
# landscape (Redmi Pad 2 emulation).