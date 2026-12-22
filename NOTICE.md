# Notice

## Geeboon's firmware

The files in `firmware/` are Geeboon's original firmware 1.31 for the HC24 and TC22 and 1.32 for the TA305 and HA310, with Geeboon's change lists. They are included unmodified, so that owners of these stations can find and install the firmware easily. Geeboon publishes the same firmware for its customers on its own download pages.

- The copyright of these files belongs to Geeboon. The MIT license of this repository does not cover them.
- `firmware/SHA256SUMS` lists their SHA-256 sums. The sum of the HC24/TC22 firmware is the same as the checked 1.31 in dfrysinger's tool.
- If Geeboon asks for the files to be removed, they will be removed.

## The beta build

`beta/fanmenu_v2/HC24_1.31_fanmenu_v2.bin` is Geeboon's firmware 1.31 with a small change by the author of this repository (C470 fan delay settings). It is shared so that owners of these stations can try the change.

- It is **not** made, checked or supported by Geeboon. It is a beta, and testing has only just started.
- The parts that come from Geeboon's firmware belong to Geeboon and are not covered by the MIT license. The added code, whose source is `beta/fanmenu_v2/fanmenu_hook.s`, is under the MIT license.
- If Geeboon asks for it to be removed, it will be removed.

## dfrysinger's unofficial-tc22-firmware-tool

The installer uses dfrysinger's [unofficial-tc22-firmware-tool](https://github.com/dfrysinger/unofficial-tc22-firmware-tool) to write the firmware. Its repository has no license, so none of its code is included here. The installer downloads one fixed version of it from GitHub only when you agree, and checks its files by their SHA-256.

## Names

Geeboon, HC24, TC22, TA305 and HA310 are used only to say which devices the files are for. This project is not affiliated with Geeboon.
