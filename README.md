# BOARDRPT

A small DOS program that writes a text report about a 386 or 486 motherboard: CPU, memory and cache speed, and optionally the chipset registers. **It does not change any chipset setting.**

The aim is to collect reports from many early boards, to learn which chipset registers control memory and cache timing. Many BIOSes never offer the fastest timing a board can handle.

**Status: new.** Version 1.6 has only been tested in a simulator so far; it differs from 1.5 only in where the text is printed. Version 1.5 has been run on a Unicorn ENDAT-486PL, a PCI board with the SiS 496 chipset. Version 1.4 has been run on an ASUS ISA-386U3 with an AMD 386DX-40, without HIMEM. Version 1.2 has also been run on that board and, for fun, on a modern PC. Version 1.1 has also run on several 486 class systems. It was written with Claude, an AI assistant.

## Running it
1. Download `BOARDRPT.COM` and copy it to a DOS floppy that is not write-protected.
2. Boot plain DOS, without EMM386, QEMM or Windows. It needs a 386 or better and about 470 KB of free conventional memory. For the largest blocks it also needs about 4 MB of free extended memory, so leave SMARTDRV and RAM disks out.
3. Run it. Anything after the name goes into the report as a note:

       BOARDRPT slow timings, 70 ns

4. It measures for a moment, then asks whether to list the chipset registers. Press Y or N.
5. It saves `BOARD1.TXT`, then `BOARD2.TXT` and so on up to 9. It never replaces a file.

## Sending a report
Paste the text of the report, and add what software cannot see:
- Board model and chipset markings
- Memory speed (for example 70 ns)
- Your BIOS memory and cache timing settings

**Two reports are best:** one with the slowest BIOS timings and one with the fastest that is stable for you. Comparing them shows which register controls what.

## What is in the report
| Section | Meaning |
|---|---|
| BIOS date, ID and text | Often identifies the board |
| CPU | Class, estimated clock, coprocessor or built-in FPU |
| Speed by block size | Where the speed drops shows the cache size |
| Memory past the cache | Main memory read, write and copy speed |
| Cache write-back check | Whether unchanged cache lines are written back to memory, which slows down reads |
| Registers | Raw values read through ports 22h/24h and 22h/23h, only if you press Y |
| PCI devices | On PCI boards only, and only if you press Y: each device on the main bus, with the chipset's registers |

The BIOS itself and the CMOS contents are not included.

## Good to know
- To read a register, the program must first send its number to port 22h. That is normally harmless, but an unfamiliar chipset could react differently and hang. Press N if unsure.
- Some chipsets use other ports or need unlocking, so the register list may be empty or incomplete.
- `NO DIFFERENCE` in the cache check means no working dirty bit, or a write-through cache. The test cannot tell which.
- `CANNOT TELL` means the cache is off, missing, or too large for the test.
- The clock is an estimate. On a Pentium or later it comes from the CPU's own cycle counter. It is left out for Cyrix-type CPUs and for newer CPUs without that counter.
- Blocks over 512 KB use extended memory. With HIMEM loaded, the program borrows up to 4 MB and gives it back. Without HIMEM, it uses memory the BIOS reports as free and switches the A20 line on through the keyboard controller, then off again. It stops at 512 KB if it finds an old VDISK-type RAM disk.
- In the block table, the last part of a large block can still be in the cache when it is written, so the write figure falls towards the real memory speed as the block grows.
- Compare speeds with other BOARDRPT reports, not with Speedsys or other tools.
- It also uses timer channel 2 for timing, as many DOS programs do, and reads the memory size from CMOS.

## Example
Two 1.2 reports from the same ASUS ISA-386U3 (UMC UM82C481AF/482AF) with 60 ns RAM, in [`reports`](reports):

| KB/s | [BIOS timing](reports/isa-386u3-v1.2-bios-timing-60ns.txt) | [Fastest](reports/isa-386u3-v1.2-setting8-60ns.txt) | Gain |
|---|---|---|---|
| Memory read | 8750 | 12354 | +41% |
| Memory write | 18602 | 29876 | +61% |
| Memory copy | 6983 | 11121 | +59% |
| Register 91h | F8 | FB | |
| Register 93h | 18 | 58 | |

The faster timing is not offered by this board's BIOS. It was set with a separate program, not with BOARDRPT. It uses 0 wait states, no fast page mode and no coprocessor delay. It passed a 50-pass memory test with 60 ns RAM; 0 wait states failed with the original 70 ns RAM.

Reports from other boards are listed in [`reports/README.md`](reports/README.md).

## Changes
**1.6**
- `BOARDRPT | MORE` and `BOARDRPT > FILE` now work. The questions still appear on the screen, and the report follows once the tests are done. `BOARDn.TXT` is saved as before. Reported by red-ray.
- The tests are the same as in 1.5.

**1.5**
- PCI boards: also lists the PCI devices on the main bus and the chipset's PCI registers, read through the PCI BIOS. Many PCI chipsets keep their settings there, so earlier reports from PCI boards do not show them.
- Nothing changes on boards without PCI, and the speed tests are the same as in 1.4.

**1.4**
- Without HIMEM, some BIOSes made the program think there was no extended memory, so blocks over 512 KB were left out. Fixed. Reports that do include those blocks are not affected.

**1.3**
- Pentium type CPUs, such as the Pentium OverDrive, are no longer called "486 class". They show "586 class", and anything later "686 class or newer".
- These CPUs now get a clock figure too.
- Nothing else changed: the speed tests are the same as in 1.2, so reports can be compared directly.

**1.2**
- Block sizes up to 4096 KB, and caches up to 2 MB can be judged (was 512 KB and 256 KB).
- **Write and copy past the cache are fixed.** In 1.0 and 1.1, part of those tests could still hit the cache on chipsets that do not load a line on a write miss, so the figures could read too high. Do not compare them with 1.2. Read figures and the write-back check are not affected.
- A 486DX shows "FPU: built in". Register rows of all `00` are left out as well as all `FF`.

**1.1** corrected the clock reading.

## UMCBITS
[`umcbits`](umcbits) holds a second program, for UMC UM82C480 boards only, that tries undocumented chipset bits one at a time to look for hidden cache settings. **Unlike BOARDRPT it changes chipset settings**, so read its README first.

## Building
Needs Python 3 and the Keystone assembler:

    pip install keystone-engine
    python build.py

SHA-256 of `BOARDRPT.COM` 1.6:

    6ad8b0449d80b4f97ae76e156421bbb6478ad9a9d28ecb490fab0eea61f603fe

## Credits
The cache write-back check was inspired by the "Always Dirty" cache thread on VOGONS: https://www.vogons.org/viewtopic.php?t=96424

## Licence
MIT, copyright (c) 2026 nzoomed. See [LICENSE](LICENSE).
