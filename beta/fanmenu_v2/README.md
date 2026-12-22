# BETA: C470 fan settings in the menu (fanmenu v2)

> **⚠️ BETA. Testing has only just started.**
>
> - This is an **unofficial modification** of Geeboon's firmware 1.31. It is not made, checked or supported by Geeboon.
> - **This version has been installed on the author's HC24 (2026-12-23), but the tests on the station have only just started.** Before that, its new code was tested on a computer, in a simulator.
> - An earlier version with a fixed 7-second delay ran on the author's HC24 and worked. The beta was installed over it.
> - **The temperatures of the power supply heatsinks have not been measured yet** with either version. The fan is the only cooling for the power supplies and the power transistor, and this build lets the fan start later than the original.
> - Going back from this version to the original has not been tried yet. Installing over a modified version worked, so it should work in the same way (see "Going back").
>
> Use it at your own risk, and only if you can watch the station while you use it. If anything seems wrong, go back to Geeboon's original 1.31.

## What it changes

With the **C470** handle, the original firmware turns the fan to 100 % as soon as the heating power goes over 60 %. Heating a C470 tip takes a lot of power for a few seconds, so the fan starts on every heat-up, even when the tip only heats to the sleep temperature and nothing is soldered.

This build adds two rows at the end of the **Tools** menu. They are shown only while a C470 tip is connected (title "Tools-C470").

| Row | Values | Step | Default |
|---|---|---|---|
| C470 Fan Delay | 5–15 s | 1 s | 7 s |
| C470 Fan Min Temp | 150–250 °C | 10 °C | 200 °C |

The rules, about every 10 ms:

1. Time with the power over 60 % **and** the tip at or above "C470 Fan Min Temp" is counted.
2. When the count reaches "C470 Fan Delay", the fan rule works as in the original: fan at 100 % at once, and it keeps running about 30 s after the load ends.
3. The count is reset only after 30 s of low power in a row. Short breaks do not reset it, so several short loads in a row add up.
4. **Safety limit:** high power with the tip below the temperature limit is counted too. After 30 s of it, the temperature limit is ignored. So the fan starts at the latest after about 45 s of high power (30 s + the delay), whatever the tip temperature.

**Not changed:** the fan's temperature rules (MOS TMP and AMB TMP still start the fan when the power stage or the inside of the station gets warm), the fan speeds, the temperature control, the maximum temperature and all protections. The other handles (T12, C245, C210, C115) work as in the original.

The About page still shows **AppVER 1.31**. You can tell this build apart by the two new rows in the Tools menu with a C470.

## Installing

Run `install_firmware.command` (see the main README), choose **3** (BETA), and type `beta` when the window asks. The rest is the same as for the original 1.31.

Your settings may be reset to their defaults. The two new rows start at 7 s and 200 °C.

## Testing

Please test in this order, and stop at the first problem:

1. **Basic check:** the station starts, the keys and the menus work, and the tip heats normally with every handle.
2. **Menu with a C470:** long press, open Tools. The last two rows are "C470 Fan Delay" and "C470 Fan Min Temp". The delay goes 5…15 and the temperature 150…250, and both stop at the ends. A short press saves.
3. **Other handles:** with another handle the two rows are not shown.
4. **Saving:** set for example 10 s and 180 °C, switch the station off and on again. The values are kept.
5. **Fan with the defaults (7 s, 200 °C):** heat up a cold C470. The fan normally does not start during heat-up. Then press the tip, at its set temperature, on a large copper area: the fan starts after about 7 s with the power bar over 60 %.
6. **Safety limit:** set "C470 Fan Min Temp" to 250 and the set temperature to 200 °C, so the tip never reaches the limit. Press the tip on a large copper area: the fan starts after about 30 s + 7 s of high power (earlier if MOS TMP or AMB TMP start it). Put the values back afterwards.
7. **Heat:** during long soldering, touch or measure the station's case and, if you can, the power supply heatsinks. If they get noticeably hotter than with the original firmware, go back to the original.

## Going back

Run `install_firmware.command` again and choose **1** (Geeboon's original 1.31). With the mains switch off, the station's update mode runs on USB power alone, so a build that does not start can still be replaced.

The two saved values stay in the station's settings memory. The original firmware does not read them, so they do nothing there.

## Files

| File | What it is |
|---|---|
| `HC24_1.31_fanmenu_v2.bin` | The beta firmware: Geeboon's 1.31 with the changes below. |
| `fanmenu_hook.s` | The source of the added code (ARM Thumb assembly). Its comments refer to the author's research notes, which are not published. |
| `SHA256SUMS` | SHA-256 sums of the two files above. |

SHA-256 of the firmware: `8aee43cd18833d0b8934fb20a1df42b5cf9ad3897ec1e52af91b61f9770266ae` (411392 bytes, the same size as the original).

Changes to the original 1.31 (560 bytes differ, nothing is moved):

| Address | Original | New |
|---|---|---|
| 0x0801B9CC | `bl Fan_ControlStep` | `bl` to the new fan step |
| 0x0801BAD8 | address of the power value | address of the new value the fan code reads |
| 0x080133DC | last instruction of the "Restore" function | jump to a short tail that writes the defaults 7 s and 200 °C, then runs the same instruction |
| 0x0803E4A0–0x0803E6FB | free (zeros) | the new code, the two row templates and the two texts |

The new values use RAM above the main stack (0x20005A00–0x20005E53) and four unused bytes in the C470 tip settings.
