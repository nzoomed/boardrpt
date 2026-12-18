# UMCBITS

A DOS program that looks for unknown cache settings on boards with the **UMC UM82C480 chipset** (UM82C481 + UM82C482). It was written to find out whether a hidden register bit could switch the cache to write-through, or make it skip writing back unchanged lines, on boards built without the "Altered Bit" RAM chip.

**Unlike BOARDRPT, this program changes chipset settings that nobody has documented.** A bad bit can hang the PC. Read the warnings below first.

**Status:** version 1.1 has been run on one real PC, an ASUS ISA-386U3 with an AMD 386DX-40. It was written with Claude, an AI assistant.

## Warnings
- Start from a **plain DOS floppy**, without EMM386, QEMM or Windows.
- **Unplug the hard disks** (and CD drive) first. A bit that corrupts memory could damage files.
- On the ASUS ISA-386U3, **bit 3 of register 92h hangs the PC**. If any bit hangs, **switch off** (do not just press reset), wait a few seconds, and carry on from the next bit.
- Nothing is saved: every bit is put back after its test, and switching off clears everything. Restart the PC when it finishes.

## Running it

    UMCBITS 92        try every unknown bit of register 92h
    UMCBITS 92 4      start at bit 4 (to carry on after a hang)

Registers it accepts: 92, 93, 94, 95, 96, 97, 98, 99, 9C, 9E. Only bits with no known use are tried: 92h bits 3-7, 93h bits 5 and 7, 97h bits 0-1, and all bits of the others. Registers that set memory size, shadowing or DRAM timing (91h, 9Ah, 9Bh, 9Dh, 9Fh, 80h-82h) are refused.

## What it does with each bit
1. Empties the cache by reading 256 KB, so no unsaved data can be lost.
2. Flips the bit and reads it back.
3. Times reads that miss the cache, after the old lines were only read and after they were written, and times reads from the cache.
4. Checks its test data and its own code.
5. Empties the cache, puts the bit back, and checks again.

## Reading the table
| You see | Meaning |
|---|---|
| Speeds as on the two `-` lines at the top | No visible effect |
| `reads` or `writes` clearly higher | Possibly a write-through or dirty-bit setting |
| `cache` drops to the other two figures | The bit turns the cache off |
| `fixed` | The bit cannot be changed |
| `DATA WRONG` | Dangerous bit. The program stops: switch off |
| The PC hangs | Note the bit on the last line, switch off, carry on from the next bit |

## Results so far
ASUS ISA-386U3, UM82C481AF/482AF, chip version (90h) 03h, 256 KB cache, no Altered Bit RAM, BIOS timing. Normal speeds: misses 8797 KB/s, cache 26000 KB/s.

| Register | Value | Bits tried | Result |
|---|---|---|---|
| 92h | 31h | 3-7 | bit 3 hangs; bits 4-5 read-only (read as 1); bits 6-7 each turn the cache off (10779 KB/s everywhere) |
| 93h | 18h | 5, 7 | no effect |
| 94h | C0h | 0-7 | bits 0-5 no effect, bits 6-7 read-only (read as 1) |
| 95h, 96h, 98h, 99h | 00h | 0-7 | no effect |
| 97h | 30h | 0, 1 | no effect |
| 9Ch, 9Eh | 03h | 0-7 | no effect (9Eh may be a copy of 9Ch) |

No hidden write-through or dirty-bit switch was found on this board. With the cache off, reads ran at 10779 KB/s, 22% faster than reads that miss the cache (8797): every miss also writes back a line, changed or not.

**Wanted:** the `Register 92h now ..h` line from a UM82C481 board that **has** the Altered Bit RAM, to see whether bits 4-5 of 92h show that it is fitted. Post it in the VOGONS "Always Dirty" thread: https://www.vogons.org/viewtopic.php?t=96424

## Building
From this folder, with Python 3 and Keystone (`pip install keystone-engine`):

    python build.py

SHA-256 of `UMCBITS.COM` 1.1:

    84b16cd606ed1d8b69cf810686b3cfb821b4de775184ba5ccbf131c67e60275b

## Licence
MIT, as the rest of this repository. See [LICENSE](../LICENSE).
