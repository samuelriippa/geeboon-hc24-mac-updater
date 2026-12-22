@ fanmenu_hook.s: C470 fan delay and fan temperature in the Tools menu (HC24 firmware 1.31)
@
@ Built and placed by tools/build_fanmenu.py. Assemble only, no linker:
@   clang --target=thumbv7m-none-eabi -mcpu=cortex-m3 -c fanmenu_hook.s -o fanmenu_hook.o
@ The code has no relocations: every address is a constant in its own literal pool,
@ and the pointers to its own functions are "BASE + (label - .Lstart) + 1".
@ Design: hc24/docs/fanmenu.md (decided by the author 2026-12-22).
@
@ Where it runs:
@ - fanmenu_step: the task Task_InputAndFan calls it about every 10 ms (one round)
@   instead of Fan_ControlStep (the `bl` at 0x0801B9CC, only when g_hw_new != 0). It
@   ends with a tail call to Fan_ControlStep, so Fan_ControlStep returns straight to
@   the task. The literal 0x0801BAD8 of Fan_ControlStep (was 0x200010F4 =
@   g_power_permille) points to FAN_POWER below.
@ - menu_vis_c470, delay_init/delay_ok, temp_init/temp_ok: called by the menu engine
@   through the two new Tools rows (row templates at the end of this file).
@ - reset_tail: Settings_ResetDefaults jumps here from 0x080133DC instead of running
@   its last instruction `pop.w {r4-r10, pc}`; reset_tail writes the two defaults and
@   then runs that same instruction.
@
@ Fan rules, one round (same in C):
@   int32_t p = g_power_permille;               /* signed, as in Fan_ControlStep */
@   uint32_t full = valid_delay() * 100;        /* 500..1500 rounds */
@   if (p > 600) {
@       low_run = 0;
@       if (tip_temp >= valid_temp() || cold >= 3000)   /* +-inf and NaN count as >= */
@           high = (high >= full) ? full : high + 1;
@       else
@           cold = cold + 1;                    /* stops at 3000 by the test above */
@   } else if (++low_run >= 3000) {
@       low_run = 3000; high = 0; cold = 0;
@   }
@   fan_power = (high >= full) ? p : 0;         /* what Fan_ControlStep reads */
@   Fan_ControlStep();                          /* tail call */
@ The tip temperature is g_raw_temp_f32 (0x200010F8), a float in deg C. It is
@ compared as an integer: for floats >= 0 the order of the bit patterns as signed
@ integers is the order of the values, and the limit T (150..250) is exactly the float
@ with the bits 0x43000000 + ((T - 128) << 16). A negative value has the sign bit set,
@ so it is below the limit. Infinity and NaN (exponent 0xFF, either sign) count as
@ at or above the limit (more cooling).
@
@ Boot setup (the first round after every boot, also a warm restart): the Tools page
@ (0x20002808) still points to its 11 rows at 0x2000246C, because the RAM initial
@ values are unpacked at every boot. The code then copies those 11 rows and the two
@ row templates to ROWS, sets the page's row pointer to ROWS and only then its row
@ count to 13, and clears the counters.
@
@ RAM (above the main stack top 0x200058C0; no code of 1.31 refers to it, and the
@ startup code neither copies nor zeroes it):
@   0x20005A00  s32  FAN_POWER  the power Fan_ControlStep reads
@   0x20005A04  u16  HIGH       counter, 0..delay*100
@   0x20005A06  u16  LOW_RUN    low-power rounds in a row, 0..3000
@   0x20005A08  u16  COLD       high-power rounds below the temperature limit, 0..3000
@   0x20005A10  13 x 0x54       ROWS, the Tools rows (to 0x20005E53)
@ Storage (C470 tip settings at 0x200000CC, bytes no code of 1.31 uses):
@   +0x08 (0x200000D4) u8   C470 Fan Delay, valid 5..15 s, default 7
@   +0x0A (0x200000D6) u16  C470 Fan Min Temp, valid 150..250 C and a multiple of 10, default 200
@ A stored value outside the valid range always means the default.
@
@ Registers: fanmenu_step pushes r4 and lr (8 bytes) and pops them before the tail
@ call; otherwise it uses r0-r3, r12 and the flags. valid_delay and valid_temp use only
@ r0, r1 and the flags. The menu functions follow the usual calling convention.
@ reset_tail uses only r4 and r5, which its pop.w restores, so r0-r3 stay as the
@ original left them.
@
@ Tags "[M:name]" mark the lines that build_fanmenu.py changes on purpose to make
@ broken copies, which its tests must reject. They are comments only.

        .syntax unified
        .thumb
        .text
        .p2align 2

        .equ    BASE, 0x0803E4A0            @ where the code is placed (CODE in build_fanmenu.py)

        .global fanmenu_step
        .type   fanmenu_step, %function
        .thumb_func
fanmenu_step:
.Lstart:
        push    {r4, lr}
        ldr     r0, .Lrows              @ r0 = ROWS, the new row array
        ldr     r2, .Lpage              @ r2 = the Tools page
        ldr     r3, [r2, #4]            @ its row pointer
        cmp     r3, r0
        beq     .Lready                 @ set up already since this boot
        @ ---- first round after a boot: build the 13 rows
        ldr     r3, .Lold_rows          @ the 11 original rows; they end where the page starts
.Lcopy_old:
        ldmia   r3!, {r1}
        stmia   r0!, {r1}
        cmp     r3, r2
        blo     .Lcopy_old
        ldr     r3, .Ltmpl              @ the two row templates in flash
        ldr     r4, .Ltmpl_end
.Lcopy_new:
        ldmia   r3!, {r1}
        stmia   r0!, {r1}
        cmp     r3, r4
        blo     .Lcopy_new
        ldr     r0, .Lrows
        str     r0, [r2, #4]            @ 1st: the page points to ROWS (its first 11 rows are the same)
        movs    r1, #13                 @ [M:count]
        strb    r1, [r2, #8]            @ 2nd: only then the page has 13 rows
        ldr     r1, .Lram
        movs    r0, #0
        str     r0, [r1, #0]            @ FAN_POWER = 0
        str     r0, [r1, #4]            @ HIGH = 0 and LOW_RUN = 0
        strh    r0, [r1, #8]            @ COLD = 0
.Lready:
        bl      .Lvalid_delay           @ r0 = delay, 5..15 s
        movs    r1, #100                @ [M:rounds]
        muls    r0, r1, r0              @ full = delay * 100 rounds
        mov     r12, r0                 @ r12 = full (500..1500)
        bl      .Lvalid_temp            @ r0 = limit T, 150..250 C
        subs    r0, #128
        lsls    r4, r0, #16
        movs    r0, #0x43
        lsls    r0, r0, #24
        adds    r4, r4, r0              @ r4 = T as float bits: 0x43000000 + ((T - 128) << 16)
        ldr     r1, .Lram               @ r1 = base of the new variables
        ldr     r0, .Lpower
        ldr     r0, [r0]                @ r0 = g_power_permille (signed, as in Fan_ControlStep)
        movw    r2, #600                @ [M:power]
        cmp     r0, r2
        ble     .Llow                   @ power <= 600 (signed): low round
        @ ---- high round
        movs    r3, #0
        strh    r3, [r1, #6]            @ LOW_RUN = 0: the run of low rounds is broken
        ldr     r2, .Ltemp
        ldr     r2, [r2]                @ r2 = g_raw_temp_f32 as bits (one aligned read)
        cmp     r2, r4
        bge     .Lcount                 @ [M:temp] tip temperature >= limit
        lsls    r3, r2, #1
        lsrs    r3, r3, #24             @ exponent
        cmp     r3, #255
        beq     .Lcount                 @ [M:nan] infinity or NaN: count (more cooling)
        ldrh    r3, [r1, #8]            @ COLD
        movw    r2, #3000               @ [M:cap]
        cmp     r3, r2
        bhs     .Lcount                 @ 30 s of high power below the limit: ignore the limit
        adds    r3, #1
        strh    r3, [r1, #8]            @ COLD += 1 (stops at 3000 by the test above)
        b       .Lout
.Lcount:
        ldrh    r2, [r1, #4]            @ HIGH
        cmp     r2, r12
        bhs     .Lfull
        adds    r2, #1
        b       .Lstore_high
.Lfull:
        mov     r2, r12                 @ HIGH = full (also when the delay was lowered)
.Lstore_high:
        strh    r2, [r1, #4]
        b       .Lout
.Llow:
        ldrh    r3, [r1, #6]
        adds    r3, #1                  @ one more low round in a row
        movw    r2, #3000
        cmp     r3, r2
        blo     .Lstore_low             @ under 30 s: HIGH and COLD stay as they are
        mov     r3, r2                  @ LOW_RUN stops at 3000
        movs    r2, #0
        strh    r2, [r1, #4]            @ [M:reset] low for 30 s in a row: HIGH = 0
        strh    r2, [r1, #8]            @ [M:coldreset] and COLD = 0
.Lstore_low:
        strh    r3, [r1, #6]
.Lout:
        ldrh    r2, [r1, #4]
        cmp     r2, r12
        bhs     .Lpass                  @ full: the fan sees the real power
        movs    r0, #0                  @ otherwise it sees 0
.Lpass:
        str     r0, [r1, #0]            @ FAN_POWER
        pop.w   {r4, lr}
        ldr     r0, .Lfan
        bx      r0                      @ tail call Fan_ControlStep; it returns to the task

@ valid_delay: r0 = the stored C470 Fan Delay if it is 5..15, otherwise 7.
.Lvalid_delay:
        ldr     r1, .Lc470
        ldrb    r0, [r1, #8]
        subs    r1, r0, #5              @ 5..15 -> 0..10; below 5 -> a big number
        cmp     r1, #10                 @ [M:delaymax]
        bls     1f
        movs    r0, #7                  @ [M:default]
1:      bx      lr

@ valid_temp: r0 = the stored C470 Fan Min Temp if it is 150..250 and a multiple of 10,
@ otherwise 200.
.Lvalid_temp:
        ldr     r1, .Lc470
        ldrh    r0, [r1, #10]
        subs    r0, #150                @ x = T - 150; below 150 -> a big number
        cmp     r0, #100
        bhi     2f                      @ T < 150 or T > 250
        movs    r1, #205
        muls    r1, r0, r1              @ x * 205
        lsrs    r1, r1, #11             @ q = x / 10 (exact for x = 0..100)
        lsls    r1, r1, #1              @ 2q
        subs    r0, r0, r1              @ x - 2q
        lsls    r1, r1, #2              @ 8q
        subs    r0, r0, r1              @ x - 10q, 0 only for a multiple of 10
        bne     2f                      @ [M:tens]
        ldr     r1, .Lc470
        ldrh    r0, [r1, #10]           @ valid: return T
        bx      lr
2:      movs    r0, #200                @ [M:tempdefault]
        bx      lr

@ menu_vis_c470(): 1 while a C470 tip is detected (g_tip_model_idx == 3), else 0.
menu_vis_c470:
        ldr     r1, .Lmodel
        ldrb    r1, [r1]
        movs    r0, #0
        cmp     r1, #3                  @ [M:vis]
        bne     3f
        movs    r0, #1
3:      bx      lr

@ delay_init(dialog, row): like Dlg_Pid_U16Init. Value 5..15 s, step 1.
delay_init:
        push    {r4, lr}
        mov     r4, r0
        mov     r0, r1
        ldr     r1, .Lrowtext
        blx     r1                      @ r0 = Lang_MenuRowText(row)
        str     r0, [r4, #0]            @ title
        bl      .Lvalid_delay
        str     r0, [r4, #4]            @ value
        movs    r0, #15                 @ [M:dlgmax]
        str     r0, [r4, #8]            @ max
        movs    r0, #5
        str     r0, [r4, #12]           @ min
        movs    r0, #1
        strb    r0, [r4, #16]           @ step
        movs    r0, #0
        str     r0, [r4, #20]           @ draw function 0: the number with the unit of the row
        pop     {r4, pc}

@ delay_ok(value, row): stores the value (the dialog keeps it within 5..15).
delay_ok:
        ldr     r1, .Lc470
        strb    r0, [r1, #8]
        ldr     r1, .Lmarkdirty
        bx      r1                      @ tail call Flash_MarkDirty

@ temp_init(dialog, row): value 150..250 C, step 10.
temp_init:
        push    {r4, lr}
        mov     r4, r0
        mov     r0, r1
        ldr     r1, .Lrowtext
        blx     r1                      @ r0 = Lang_MenuRowText(row)
        str     r0, [r4, #0]            @ title
        bl      .Lvalid_temp
        str     r0, [r4, #4]            @ value
        movs    r0, #250
        str     r0, [r4, #8]            @ max
        movs    r0, #150
        str     r0, [r4, #12]           @ min
        movs    r0, #10
        strb    r0, [r4, #16]           @ step
        movs    r0, #0
        str     r0, [r4, #20]           @ draw function 0: the number with the unit of the row
        pop     {r4, pc}

@ temp_ok(value, row): stores the value (the dialog keeps it within 150..250).
temp_ok:
        ldr     r1, .Lc470
        strh    r0, [r1, #10]
        ldr     r1, .Lmarkdirty
        bx      r1                      @ tail call Flash_MarkDirty

@ reset_tail: the end of Settings_ResetDefaults (restore, boot without a valid record,
@ serial command). Writes the two defaults, then the original last instruction.
reset_tail:
        ldr     r4, .Lc470
        movs    r5, #7                  @ [M:restoredefault]
        strb    r5, [r4, #8]            @ [M:restore] C470 Fan Delay = 7
        movs    r5, #200
        strh    r5, [r4, #10]           @ C470 Fan Min Temp = 200
        pop.w   {r4, r5, r6, r7, r8, r9, r10, pc}
code_end:

        .p2align 2
.Lrows:      .word   0x20005A10         @ ROWS
.Lpage:      .word   0x20002808         @ the Tools page
.Lold_rows:  .word   0x2000246C         @ its 11 rows (11 x 0x54 bytes, up to the page)
.Ltmpl:      .word   BASE + (row_templates - .Lstart)
.Ltmpl_end:  .word   BASE + (row_templates_end - .Lstart)
.Lram:       .word   0x20005A00         @ FAN_POWER, HIGH, LOW_RUN, COLD
.Lpower:     .word   0x200010F4         @ g_power_permille (not changed)
.Ltemp:      .word   0x200010F8         @ g_raw_temp_f32 (not changed)
.Lfan:       .word   0x0801B92B         @ Fan_ControlStep, Thumb bit set
.Lc470:      .word   0x200000CC         @ C470 tip settings
.Lmodel:     .word   0x200017E0         @ g_tip_model_idx (u8)
.Lrowtext:   .word   0x0800E5AB         @ Lang_MenuRowText, Thumb bit set
.Lmarkdirty: .word   0x08013487         @ Flash_MarkDirty, Thumb bit set

@ The two new Tools rows (0x54 bytes each), copied to ROWS + 11 * 0x54 at boot.
@ +0x00 visibility, +0x04..+0x38 the text of the 14 languages, +0x3C unit (inline,
@ up to 4 bytes), +0x40 0, +0x44 action, +0x48 dialog init, +0x4C dialog ok,
@ +0x50 parameter.
        .p2align 2
row_templates:
        .word   BASE + (menu_vis_c470 - .Lstart) + 1
        .rept   14
        .word   BASE + (text_delay - .Lstart)
        .endr
        .byte   0x53, 0, 0, 0           @ "S"
        .word   0
        .word   0x0801D681              @ UI_EnterDialogScreen
        .word   BASE + (delay_init - .Lstart) + 1
        .word   BASE + (delay_ok - .Lstart) + 1
        .word   0

        .word   BASE + (menu_vis_c470 - .Lstart) + 1
        .rept   14
        .word   BASE + (text_temp - .Lstart)
        .endr
        .byte   0xE2, 0x84, 0x83, 0     @ "℃" in UTF-8, as in "Set Sleep Temp."
        .word   0
        .word   0x0801D681              @ UI_EnterDialogScreen
        .word   BASE + (temp_init - .Lstart) + 1
        .word   BASE + (temp_ok - .Lstart) + 1
        .word   0
row_templates_end:

text_delay:  .asciz  "C470 Fan Delay"
text_temp:   .asciz  "C470 Fan Min Temp"
        .p2align 2
code_image_end:
        .size   fanmenu_step, code_image_end - fanmenu_step
