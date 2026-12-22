# HC24 / TC22 firmware installer for macOS

An unofficial script that installs firmware on a **Geeboon HC24** soldering station from a Mac. It should also work on the **TC22**, which uses the same firmware file. You do not need to type commands: the window tells you what to do.

This project is not made by Geeboon and is not supported by them. Use it at your own risk.

It can also install a **beta** build with C470 fan delay settings in the menu. **Testing of the beta has only just started**; see "Beta: C470 fan settings" below.

**Experimental:** it can also install Geeboon's original firmware 1.32 on a **TA305** or **HA310**. Nobody has tried this yet; see "Firmware for the TA305 and HA310" below.

**Why a script?** The station accepts a firmware file only when the computer writes its update disk in a certain order. A normal copy in Finder or with `cp` finishes, but the station does not start the update.

## Important: the cable

**A USB-C–to–USB-C cable does not work.** The update failed with it on the author's HC24.

On a Mac that has only USB-C ports, you need both of these:

1. a **USB-C → USB-A adapter** (plugged into the Mac);
2. a **USB-A → USB-C cable** that also carries data, not a charge-only cable (from the adapter to the station).

On a Mac with a USB-A port, the USB-A → USB-C cable alone is enough.

## What is included

| File | What it is |
|---|---|
| `install_firmware.command` | The installer script. Double-click it in Finder. |
| `firmware/HC24_TC22/1.31/HC24_TC22_1.31RELEASE_MAINLANG.bin` | Geeboon's original firmware 1.31 for the HC24 and TC22, unmodified. |
| `firmware/HC24_TC22/1.31/HC24_TC22_1.31.txt` | Geeboon's change list for 1.31. |
| `firmware/TA305_HA310/1.32/` | Geeboon's original firmware 1.32 for the **TA305 and HA310**, unmodified, with its change list. The script can install it (choice 4, **EXPERIMENTAL**, not yet tried); see "Firmware for the TA305 and HA310" below. |
| `firmware/SHA256SUMS` | SHA-256 sums of the firmware files and change lists. |
| `beta/fanmenu_v2/` | **BETA**: a modified 1.31 with C470 fan delay settings in the menu, its source and its guide. Not from Geeboon. |
| `flash_build.py` | Helper that sends the beta build and the TA305/HA310 firmware (the writing tool accepts only the original HC24/TC22 files). |

The script installs only Geeboon's original **1.31** or **1.28** for the HC24 and TC22, the beta build, or (experimental) Geeboon's original **1.32** for the TA305 and HA310. It checks the file's SHA-256 first and refuses any other file.

| Version | SHA-256 |
|---|---|
| 1.31 | `e60e63c8ac591063883c2eb3dd6ec8de7eee5936072f7dcebc7914a31b1bf18f` |
| 1.28 | `d32587afc1933f8d40611ce8b76ea0dbeda20cd246104a4bfae17553427e6b15` (not included; if you have a copy, for example from Geeboon's website, drag it into the window) |
| fanmenu v2 (BETA) | `8aee43cd18833d0b8934fb20a1df42b5cf9ad3897ec1e52af91b61f9770266ae` |
| TA305/HA310 1.32 (EXPERIMENTAL) | `f7bf4fd95d40472afd14b41dd0617d14e66d4719ff2161d2cdf7393a02f7ad76` |

## Firmware for the TA305 and HA310

The repository also has the newest firmware for Geeboon's other two soldering stations, so that all of Geeboon's newest station firmware is in one place:

| Station | Version | File | SHA-256 |
|---|---|---|---|
| TA305, HA310 | 1.32 | `firmware/TA305_HA310/1.32/HA310_TA305_1.32MAINLANG.bin` | `f7bf4fd95d40472afd14b41dd0617d14e66d4719ff2161d2cdf7393a02f7ad76` |

- Downloaded on 2026-12-23 from Geeboon's TA305 and HA310 pages (the link "HA310_TA305 1.32 20261115.bin", package `HA310_TA305_1.32.zip`, SHA-256 `7ed0cd8abeaee121aad4ca07ca4164065958a8543b9d16b8f604c233ec541e5b`). The package is byte for byte the same as the one in the community archive https://github.com/pwunkz14/Geeboon-HC24-TC22-TA305-HA310-firmware.
- The change list in the package is named `更新HA310_TA305_1.31MAINLANG.txt` and speaks of 1.31, although the firmware file is named 1.32. It is here as `update_notes.txt`, unmodified.
- **Installing it with this script is EXPERIMENTAL: nobody has tried it yet.** Choose **4** in the script's list, and type your station's model (TA305 or HA310) when asked.
  - **Why it is expected to work:** the TA305 and HA310 update the same way as the HC24 and TC22. The display says "USB ON" or "UPDATA", the computer shows the same `GEEBOON-MSD` disk, and at the end the display says "UPDATA SUCCESS! Please unplug USB". Sources: a guide by u/Gazz_292 on Reddit, https://www.reddit.com/r/soldering/comments/1ny12t1/how_to_update_your_geeboon_solder_station_firmware/, and a video made from it, https://www.youtube.com/watch?v=zUvFAQcq4so.
  - **What is different:** the USB-C port is on the **back** of the TA305 and HA310. `flash_build.py` sends the file with the same writes as the HC24's 1.31, fitted to the file's size. On the station's disk it names the file `HA310_TA305_1.32MAINLANG.bin`, as a copy in Windows would.
  - **What protects the station:** before writing, the writing tool reads the station's update disk and checks that it is exactly like the HC24's (USB identity, size, boot sector, empty file table and folder). If anything differs, the script stops and writes nothing. On the HC24 the update mode is in the boot program, which the firmware file does not change, so a failed try can be repeated. The TA305 and HA310 are expected to behave the same, but this is not confirmed.
  - **If you try it,** please tell how it went in an issue: https://github.com/samuelriippa/hc24-mac-updater/issues. Include the script's messages and the AppVER on the About page.
- Geeboon's own way is to copy the `.bin` file to the station's update disk on a Windows PC.

## Beta: C470 fan settings (fanmenu v2)

> **⚠️ BETA. Testing has only just started.** This is an unofficial modification of Geeboon's firmware 1.31. It has been installed on the author's HC24, but the tests on the station have only just started, and the temperatures of the power supply heatsinks have not been measured. Use it at your own risk.

With the C470 handle, the original firmware starts the fan at full speed on every heat-up, because heating the tip takes a lot of power for a few seconds. The beta adds two rows to the Tools menu, **C470 Fan Delay** (5–15 s) and **C470 Fan Min Temp** (150–250 °C), so that the fan starts only when high power lasts longer. For safety the fan still starts at the latest after about 45 s of high power, and its temperature rules are not changed.

To install it, choose **3** in the script and type `beta`. To go back, run the script again and choose **1**. Read [`beta/fanmenu_v2/README.md`](beta/fanmenu_v2/README.md) before installing: it has the details, the tests and how to go back.

## What you need

- A Mac with Python 3.9 or newer. Apple's Python from the Command Line Tools is enough, and Homebrew's works too. If the script says that Python was not found, see "Installing Python" below.
- The cable and adapter described above. **Not a USB-C–to–USB-C cable.**
- An internet connection the first time, to download the writing tool (see below).
- Your Mac password (administrator rights). Reading and writing the station's disk directly needs them.

## Installing Python (only if needed)

You do not need to update Python: the version that comes with Apple's Command Line Tools (3.9) is enough. Many Macs already have it. If the script stops with "Python 3.9 or newer was not found":

1. Open **Terminal**: press Cmd + Space, type `Terminal` and press Enter.
2. Type `xcode-select --install` and press Enter.
3. A window opens. Click **Install** and accept the license. The download takes a few minutes.
4. When it is done, close Terminal and double-click `install_firmware.command` again.

If Terminal says the tools are already installed, Python is there. Then check the version with `python3 --version`; it must be 3.9 or newer.

## Steps

1. Download this repository (**Code → Download ZIP**, then open the ZIP) or clone it with git.
2. Double-click `install_firmware.command` in Finder. The first time, macOS may refuse to open it. Then right-click the file, choose **Open**, and confirm.
3. Press Enter to choose Geeboon's original 1.31. (On a TA305 or HA310, type 4; see "Firmware for the TA305 and HA310" above.)
4. If the writing tool is missing, the script asks whether it may download it. Answer `y`.
5. When the window asks:
   - switch the station's mains switch **off**;
   - connect the cable (on the TA305 and HA310 the USB-C port is on the back);
   - wait until the station's display says **"USB ON"**.

   Do not open the `GEEBOON-MSD` disk in Finder.
6. The window asks for your **Mac password**, the one you use to log in. Nothing is shown while you type it. The script then reads the station's update disk and checks it, without writing.
7. Type `yes` and press Enter. The firmware is sent.
8. Watch the station's display. When it says **"UPDATA SUCCESS! PLEASE UNPLUG USB"**:
   - unplug the cable;
   - switch the mains on;
   - check the version on the **About** page (AppVER).

**Your settings may be reset to their defaults.** On the author's HC24 they were reset when going from 1.27 to 1.31. Write down your tip settings before updating.

## If something goes wrong

- With the mains switch off, the station's update mode runs on USB power alone, without the installed firmware. So you can unplug, plug in again, and run the script again.
- If the display shows a counter that stops partway, leave the cable connected for a minute before unplugging.
- The script stops with a message at every check that fails. Nothing is written before you type `yes`.

## The writing tool

The writing is done by dfrysinger's [unofficial-tc22-firmware-tool](https://github.com/dfrysinger/unofficial-tc22-firmware-tool), which writes the disk directly in the order that Windows uses. All credit for working out the write order goes to its author. It is not part of this repository, and its repository has no license, so it is not included here.

- The script uses one fixed version of it, commit `2197c0a`, whose code was read through before use. The script checks the SHA-256 of the four files it runs, and stops if they differ.
- If the tool is not in the folder `writing-tool` next to the script, the script offers to download that version from GitHub. It downloads nothing without your answer.

## Tested

- 2026-12-22, HC24 with BootVER 1.02 and HardVER 3.05: 1.27 → 1.31 installed on a Mac with the writing tool's commands typed by hand ("UPDATA SUCCESS", then AppVER 1.31).
- The script itself has been tested without a station: the firmware choice, the file checks, the check of the writing tool, and waiting for the station. Its first run with a connected station is still to be done.
- Not tested on a TC22.
- Not tried on a TA305 or HA310. The TA305/HA310 choice was tested on 2026-12-23 without a station: the file check, the model question, the connection instructions, and the file name change on the writing tool's recorded directory entries.
- The beta build was installed on the author's HC24 on 2026-12-23. Its tests on the station have only just started (see its guide).

## Good to know

- This script does not change the station's boot program (bootloader). The firmware file does not contain it.
- **Where to get firmware from Geeboon:** open Geeboon's website https://geeboon.com/en/, choose your station under **Products**, and look for the firmware on the station's own page. Direct links: HC24 https://geeboon.com/en/sys-pd/66.html, TC22 https://geeboon.com/en/sys-pd/63.html, TA305 https://geeboon.com/en/sys-pd/53.html, HA310 https://geeboon.com/en/sys-pd/31.html.
  - **The link named "TC22_HC24_1.32 20261110.bin" gives version 1.31.** Checked on 2026-12-22: it downloads `HC24_TC22_1.31.zip`, which is byte for byte the same package as the 1.31 in this repository. So 1.31 is the newest firmware available, and there is no 1.32 to download.
  - The script accepts only the versions whose SHA-256 it knows (see the table above). A newer version from Geeboon is refused until the script is updated.

## License

The script, the helper, the beta's source `fanmenu_hook.s` and the documents are under the MIT license (`LICENSE`). The firmware files, including the beta `.bin`, are based on Geeboon's firmware and are not covered by it; see `NOTICE.md`.
