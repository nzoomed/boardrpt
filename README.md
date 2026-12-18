# BOARDRPT

A small DOS program that writes a text report about a 386 or 486 motherboard: CPU, memory and cache speed, and optionally the chipset registers. **It does not change any chipset setting.**

The aim is to collect reports from many early boards, to learn which chipset registers control memory and cache timing. Many BIOSes never offer the fastest timing a board can handle.

**Status: new.** Version 1.1 has been run on one real PC, an ASUS ISA-386U3 with an AMD 386DX-40. It has not been run on a real 486 yet. It was written with Claude, an AI assistant.

## Running it
1. Download `BOARDRPT.COM` and copy it to a DOS floppy that is not write-protected.
2. Boot plain DOS, without EMM386, QEMM or Windows. It needs a 386 or better and about 400 KB of free conventional memory.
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
| CPU | Class, estimated clock, coprocessor |
| Speed by block size | Where the speed drops shows the cache size |
| Memory past the cache | Main memory read, write and copy speed |
| Cache write-back check | Whether unchanged cache lines are written back to memory, which slows down reads |
| Registers | Raw values read through ports 22h/24h and 22h/23h, only if you press Y |

The BIOS itself and the CMOS contents are not included.

## Good to know
- To read a register, the program must first send its number to port 22h. That is normally harmless, but an unfamiliar chipset could react differently and hang. Press N if unsure.
- Some chipsets use other ports or need unlocking, so the register list may be empty or incomplete.
- `NO DIFFERENCE` in the cache check means no working dirty bit, or a write-through cache. The test cannot tell which.
- `CANNOT TELL` means the cache is off, missing, or larger than 256 KB.
- The clock is an estimate. It is left out for Cyrix-type CPUs and for anything newer than a 486.
- Compare speeds with other BOARDRPT reports, not with Speedsys or other tools.
- It also uses timer channel 2 for timing, as many DOS programs do, and reads the memory size from CMOS.

## Example
Three reports from the same ASUS ISA-386U3 (UMC UM82C481AF/482AF), in [`reports`](reports):

| KB/s | [BIOS timing](reports/isa-386u3-bios-timing.txt) | [Faster timing](reports/isa-386u3-fast-timing.txt) | [Fastest, 60 ns RAM](reports/isa-386u3-setting8-60ns.txt) |
|---|---|---|---|
| Memory read | 8797 | 11382 | 12415 |
| Memory write | 23410 | 25412 | 30649 |
| Memory copy | 9357 | 12647 | 13960 |
| Register 91h | F8 | FE | FB |
| Register 93h | 18 | 58 | 58 |

The faster timings are not offered by this board's BIOS. They were set with a separate program, not with BOARDRPT. The fastest one (0 wait states, fast page mode, no coprocessor delay) passed a 50-pass memory test with 60 ns RAM, but failed with the original 70 ns RAM.

## UMCBITS
[`umcbits`](umcbits) holds a second program, for UMC UM82C480 boards only, that tries undocumented chipset bits one at a time to look for hidden cache settings. **Unlike BOARDRPT it changes chipset settings**, so read its README first.

## Building
Needs Python 3 and the Keystone assembler:

    pip install keystone-engine
    python build.py

SHA-256 of `BOARDRPT.COM` 1.1:

    063c955f84784c65f966961869b23495fbb1a8a48776f53bfe57d2d0dfc5b976

## Credits
The cache write-back check was inspired by the "Always Dirty" cache thread on VOGONS: https://www.vogons.org/viewtopic.php?t=96424

## Licence
MIT, copyright (c) 2026 nzoomed. See [LICENSE](LICENSE).
