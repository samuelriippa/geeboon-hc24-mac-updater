#!/bin/zsh
# Install Geeboon's original firmware (or the beta build in beta/) on an HC24
# or TC22 soldering station from a Mac. EXPERIMENTAL, not yet tried: Geeboon's
# original 1.32 on a TA305 or HA310.
#
# Double-click this file in Finder. (The first time, macOS may refuse:
# then right-click it, choose Open, and confirm.)
#
# What it does, step by step:
#   1. Lets you pick the firmware and checks its SHA-256. Accepted: Geeboon's
#      original 1.31 (included in this repository) and 1.28, and the BETA build
#      beta/fanmenu_v2 (asks you to type "beta" first). EXPERIMENTAL: Geeboon's
#      original 1.32 for the TA305 and HA310 (asks you to type the model first).
#   2. Finds dfrysinger's unofficial-tc22-firmware-tool, which does the actual
#      writing. If it is missing, it offers to download one fixed version of it
#      from GitHub, and checks the files it runs by their SHA-256.
#   3. Waits until the station is connected in update mode ("USB ON").
#   4. Reads the station's update disk without writing (asks for your Mac
#      password, because reading the disk directly needs administrator rights).
#   5. Asks you to type "yes", then sends the firmware.
#
# Usage from a terminal (optional):
#   ./install_firmware.command [firmware.bin]
# Without a file it offers a list: the original 1.31 from firmware/HC24_TC22/1.31/, a
# file you drag into the window, the beta build, or the TA305/HA310 1.32.
#
# See README.md.

set -u

HERE=${0:A:h}                 # folder of this script
DEFAULT_FW=$HERE/firmware/HC24_TC22/1.31/HC24_TC22_1.31RELEASE_MAINLANG.bin
BETA_FW=$HERE/beta/fanmenu_v2/HC24_1.31_fanmenu_v2.bin
TA305_FW=$HERE/firmware/TA305_HA310/1.32/HA310_TA305_1.32MAINLANG.bin
ISSUES_URL=https://github.com/samuelriippa/hc24-mac-updater/issues

SHA_131=e60e63c8ac591063883c2eb3dd6ec8de7eee5936072f7dcebc7914a31b1bf18f
SHA_128=d32587afc1933f8d40611ce8b76ea0dbeda20cd246104a4bfae17553427e6b15
SHA_FANMENU2=8aee43cd18833d0b8934fb20a1df42b5cf9ad3897ec1e52af91b61f9770266ae   # BETA
SHA_TA305_132=f7bf4fd95d40472afd14b41dd0617d14e66d4719ff2161d2cdf7393a02f7ad76  # TA305/HA310, EXPERIMENTAL

# dfrysinger's tool: the version that was read through and used on an HC24 (2026-12-22)
TOOL_DIR=${HC24_TOOL_DIR:-$HERE/writing-tool}
TOOL_URL=https://github.com/dfrysinger/unofficial-tc22-firmware-tool
TOOL_COMMIT=2197c0aa0f2fdc5ea6c4e6f119316f02207374e5
typeset -A TOOL_SHA
TOOL_SHA=(
  tc22_flash.py        f8ceb43e43268e535c514577ca83d3c424a405fbd66c76bda015c1a1a5e7fac7
  tc22_layout.py       f07ca15800c79c0211121e578d9a22a27fea68d5f5d7315e07087f6207e0203d
  tc22_replay_image.py b0a5d1414d1f28aacdc63bd176c5a40cac0fbe3808b413bd5f101a98daeaca20
  tc22_theme.py        35c2c669ccccc9ef83a5320ddb2a27d4383f8d3580462771ddf85b8e28aef07b
)

WAIT_SECONDS=${HC24_WAIT_SECONDS:-300}   # how long to wait for the station
VOLUME=/Volumes/GEEBOON-MSD

# ---------- helpers ----------

step()  { print -r -- ""; print -r -- "=== $1 ==="; }
info()  { print -r -- "$1"; }
close_window() {
  print -r -- ""
  read -r "?Press Enter to close this window. "
  exit ${1:-0}
}
stop()  { print -r -- ""; print -r -- "STOPPED: $1"; close_window 1; }
ask_yes_no() {   # default: no
  local answer
  read -r "answer?$1 [y/N] "
  [[ $answer == [yY]* ]]
}
sha256() { shasum -a 256 "$1" | cut -d' ' -f1; }

tool_ok() {      # are the files the script runs exactly the reviewed ones?
  local dir=$1 name
  for name in ${(k)TOOL_SHA}; do
    [[ -f $dir/$name ]] || return 1
    [[ $(sha256 "$dir/$name") == $TOOL_SHA[$name] ]] || return 1
  done
  return 0
}

print -r -- "HC24 / TC22 firmware installer for macOS (unofficial)"
print -r -- "Press Ctrl+C at any time to stop. Nothing is written before you type \"yes\"."

PY=""
for candidate in /opt/homebrew/bin/python3 /usr/local/bin/python3 /usr/bin/python3; do
  if [[ -x $candidate ]] && "$candidate" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)' 2>/dev/null; then
    PY=$candidate
    break
  fi
done
[[ -n $PY ]] || stop "Python 3.9 or newer was not found. Install Apple's Command Line Tools: open Terminal and run  xcode-select --install"

drag_file() {
  local input
  local -a words
  info "Drag the firmware .bin file into this window, then press Enter."
  read -r "input?File: "
  words=(${(z)input})
  FW=${(Q)words[1]:-}
  [[ $FW == "~/"* ]] && FW=$HOME/${FW#\~/}
}

# ---------- 1. firmware file ----------

step "1/5  Firmware"
FW=""
if (( $# >= 1 )); then
  FW=$1
elif [[ -f $DEFAULT_FW ]]; then
  info "Which firmware do you want to install?"
  info "  1 = HC24 or TC22: Geeboon's original 1.31 (included)"
  info "  2 = another file (you drag it into this window)"
  [[ -f $BETA_FW ]] && info "  3 = HC24 or TC22: BETA with C470 fan delay settings in the menu (testing has only just started)"
  [[ -f $TA305_FW ]] && info "  4 = TA305 or HA310: Geeboon's original 1.32 (included; EXPERIMENTAL, not yet tried)"
  read -r "answer?Type a number and press Enter [1]: "
  case ${answer:-1} in
    1) FW=$DEFAULT_FW ;;
    2) drag_file ;;
    3) [[ -f $BETA_FW ]] || stop "The beta file is missing: $BETA_FW"; FW=$BETA_FW ;;
    4) [[ -f $TA305_FW ]] || stop "The TA305/HA310 file is missing: $TA305_FW"; FW=$TA305_FW ;;
    *) stop "No such choice: $answer" ;;
  esac
else
  drag_file
fi
[[ -n $FW && -f $FW ]] || stop "Firmware file not found: $FW"

FW_BUILD=""
TA=""            # set for the TA305/HA310 firmware
case $(sha256 "$FW") in
  $SHA_131) FW_VERSION=1.31 ;;
  $SHA_128) FW_VERSION=1.28 ;;
  $SHA_FANMENU2) FW_VERSION=1.31; FW_BUILD="HC24_1.31_fanmenu_v2 (BETA)" ;;
  $SHA_TA305_132) FW_VERSION=1.32; TA=1 ;;
  *) stop "This is not Geeboon's original 1.31 or 1.28 file, the TA305/HA310 1.32, nor the beta build of this repository (SHA-256 does not match): $FW" ;;
esac
info "File: ${FW:t}"
if [[ -n $TA ]]; then
  info "Checked: Geeboon's original firmware 1.32 for the TA305 and HA310 (SHA-256 matches)."
  info ""
  info "EXPERIMENTAL: this script has not yet been tried on a TA305 or HA310."
  info "Their update mode looks the same as the HC24's (the same GEEBOON-MSD disk and the"
  info "same messages on the display), so it is expected to work, but nobody has tried it yet."
  info "Before writing, the script checks that the station's update disk is exactly like the"
  info "HC24's. If anything differs, it stops and writes nothing."
  info "Install this only on a TA305 or HA310. Use it at your own risk."
  info "If you try it, please tell how it went: $ISSUES_URL"
  read -r "answer?Type your station's model (TA305 or HA310) and press Enter: "
  case ${(U)answer} in
    TA305|HA310) ;;
    *) stop "Not continued. Nothing was written." ;;
  esac
elif [[ -n $FW_BUILD ]]; then
  info "Checked: the beta build $FW_BUILD (SHA-256 matches)."
  info ""
  info "WARNING: this is a BETA. It is a modification of Geeboon's firmware 1.31,"
  info "not made or supported by Geeboon. Testing has only just started:"
  info "  - it has been installed on one station, and its tests there have only just started;"
  info "  - the temperatures of the power supply heatsinks have not been measured yet."
  info "It lets the fan start later with the C470 handle (5-15 s, at the latest after"
  info "about 45 s of high power). The fan's temperature rules are not changed."
  info "Read beta/fanmenu_v2/README.md first. Use it at your own risk."
  read -r "answer?Type beta and press Enter to continue: "
  [[ $answer == beta ]] || stop "Not continued. Nothing was written."
else
  info "Checked: Geeboon's original firmware $FW_VERSION for the HC24 and TC22 (SHA-256 matches)."
fi
if [[ -n $TA ]]; then
  PORT="the USB-C port on the BACK of the station"; ON='"USB ON" or "UPDATA"'
else
  PORT="the station's USB-C port"; ON='"USB ON"'
fi

# ---------- 2. Python and the writing tool ----------

step "2/5  Tools"
info "Python: $PY"

if ! tool_ok "$TOOL_DIR"; then
  if [[ -e $TOOL_DIR ]]; then
    stop "The folder $TOOL_DIR exists, but its files are not the checked version ($TOOL_COMMIT). Move the folder away and run this again."
  fi
  info "The writing is done by dfrysinger's unofficial-tc22-firmware-tool, which is not part of this repository."
  info "Source:  $TOOL_URL"
  info "Version: $TOOL_COMMIT (the one that was read through and tested on an HC24)"
  ask_yes_no "Download it now into $TOOL_DIR?" || stop "Nothing was downloaded."
  TMP=$(mktemp -d -t hc24-tool) || stop "Could not make a temporary folder."
  curl -fsSL -o "$TMP/tool.tar.gz" "$TOOL_URL/archive/$TOOL_COMMIT.tar.gz" || stop "Download failed. Check the internet connection."
  mkdir "$TMP/x" && tar -xzf "$TMP/tool.tar.gz" -C "$TMP/x" || stop "Could not unpack the download."
  SRC=$TMP/x/unofficial-tc22-firmware-tool-$TOOL_COMMIT
  tool_ok "$SRC" || stop "The downloaded files are not the checked version. Nothing was installed."
  mkdir -p "${TOOL_DIR:h}" && mv "$SRC" "$TOOL_DIR" || stop "Could not move the tool into $TOOL_DIR."
  rm -rf "$TMP"
fi
info "Writing tool: checked version found in $TOOL_DIR"

run_tool()      { ( cd "$TOOL_DIR" && "$PY" -B -E -s tc22_flash.py "$@" ); }
run_tool_root() { ( cd "$TOOL_DIR" && sudo "$PY" -B -E -s tc22_flash.py "$@" ); }

# ---------- 3. connect the station ----------

step "3/5  Connect the station"
if [[ ! -d $VOLUME ]]; then
  info "  a. Switch the station's mains switch OFF."
  info "  b. Connect $PORT to the Mac with a USB-A-to-USB-C cable."
  info "     (USB-C-to-USB-C cables did not work on the HC24. On a Mac with only USB-C ports,"
  info "     use a USB-C to USB-A adapter.)"
  info "  c. Wait until the station's display says $ON."
  info "  Do not open the GEEBOON-MSD disk in Finder."
  info ""
  print -n -r -- "Waiting for the station"
  waited=0
  while [[ ! -d $VOLUME ]]; do
    (( waited >= WAIT_SECONDS )) && { print; stop "The station's disk GEEBOON-MSD did not appear. Check the cable and that the display says $ON."; }
    sleep 2; (( waited += 2 )); print -n "."
  done
  print -r -- " found."
  sleep 3   # let macOS finish mounting the disk
fi

if [[ -n $(find "$VOLUME" -maxdepth 1 \( -iname '*.bin' -o -iname '*.gbn' \) 2>/dev/null) ]]; then
  stop "The station's disk already has a firmware file from an earlier try. Unplug the USB cable, plug it in again, and run this again."
fi

run_tool || stop "The station was not recognized (see the message above). Check that only one station is connected and that its display says $ON."

# ---------- 4. read check ----------

step "4/5  Check the station's update disk (reads only, writes nothing)"
info "macOS now asks for your Mac password (the one you use to log in)."
info "Nothing is shown while you type it. Press Enter when done."
run_tool_root --read-media || stop "The check failed (see the message above). Nothing was written."

# ---------- 5. install ----------

step "5/5  Install"
if [[ -n $TA ]]; then
  # The TA305/HA310 file: sent through flash_build.py, because dfrysinger's tool
  # accepts only the HC24/TC22 originals. The same writes, fitted to the file's
  # size, with the file's own name on the station's disk.
  send() { sudo "$PY" -I -B "$HERE/flash_build.py" "$TOOL_DIR" "$FW"; }
  info "Ready to install Geeboon's original firmware 1.32 for the TA305 and HA310 (EXPERIMENTAL)."
elif [[ -n $FW_BUILD ]]; then
  # The beta build: the same writes as the original 1.31, sent through
  # flash_build.py, because dfrysinger's tool accepts only original files.
  send() { sudo "$PY" -I -B "$HERE/flash_build.py" "$TOOL_DIR" "$FW"; }
  info "Ready to install the BETA build $FW_BUILD."
  info "It is not Geeboon's original firmware. The About page still shows AppVER 1.31."
  info "To go back later: run this again and choose 1 (Geeboon's original 1.31)."
else
  if [[ $FW_VERSION == 1.31 ]]; then
    # The value only chooses where the data starts on the update disk (sector 52,
    # the most tested layout). The installed version does not matter in update mode.
    ARGS=(--write --installed-version 1.31 "$FW")
  else
    ARGS=(--write --allow-downgrade --installed-version 1.31 "$FW")
  fi
  send() { run_tool_root "${ARGS[@]}"; }
  info "Ready to install Geeboon's original firmware $FW_VERSION."
fi
info "Your settings may be reset to their defaults."
info "After this, do not unplug the cable until the station's display says \"UPDATA SUCCESS\"."
read -r "answer?Type yes and press Enter to install: "
[[ $answer == yes ]] || stop "Not installed. Nothing was written."

if ! send; then
  info ""
  info "The writing stopped with an error (see above)."
  info "Look at the station's display. If it shows progress, leave the cable connected for a while."
  info "If it does not finish: unplug the cable, plug it in again (mains switch still off) and run this again."
  info "The station's update mode works on USB power alone, so you can always try again."
  if [[ -n $TA ]]; then
    info "If the error came before \"Write 1/...\", nothing was written."
    info "Please tell what the message was, so that the script can be fixed: $ISSUES_URL"
  fi
  close_window 1
fi

info ""
info "Done on the Mac side. Now look at the station's display:"
info "  - \"UPDATA SUCCESS! PLEASE UNPLUG USB\": installed. Unplug the cable, switch the mains on,"
info "    and check the version on the About page (AppVER $FW_VERSION)."
[[ -n $FW_BUILD ]] && info "    The beta also shows 1.31; beta/fanmenu_v2/README.md tells how to test it."
[[ -n $TA ]] && info "    Please tell how it went and which AppVER the About page shows: $ISSUES_URL"
info "  - A counter that stops partway: leave the cable connected for a minute. If nothing"
info "    changes, unplug, plug in again (mains switch off) and run this again."
close_window 0
