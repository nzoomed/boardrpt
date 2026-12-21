# Board reports

BOARDRPT reports collected so far. Figures are KB/s for memory past the cache.

| Board | Chipset | CPU | L2 | Setting | Read | Write | Copy | Dirty bit | File | Source |
|---|---|---|---|---|---|---|---|---|---|---|
| ASUS ISA-386U3 | UMC UM82C481AF/482AF | 386DX-40 | 256 KB | BIOS timing (91h=F8) | 8797 | 23410 | 9357 | none (no altered-bit RAM fitted) | isa-386u3-bios-timing.txt | nzoomed |
| ASUS ISA-386U3 | UMC UM82C481AF/482AF | 386DX-40 | 256 KB | 1 WS fast page, 70 ns (91h=FE, 93h=58) | 11382 | 25412 | 12647 | none | isa-386u3-fast-timing.txt | nzoomed |
| ASUS ISA-386U3 | UMC UM82C481AF/482AF | 386DX-40 | 256 KB | 0 WS, 60 ns (91h=FB, 93h=58) | 12415 | 30649 | 13960 | none | isa-386u3-setting8-60ns.txt | nzoomed |
| 386 board, BIOS 07/01/91 | SiS Rabbit 310/320/330 | Intel DX4-100 (upgrade) | 64 KB | DRAM CAS wait 1 | 20154 | 41866 | 12008 | no difference | sis-rabbit-386-dx4-cas1-mikesg.txt | MikeSG |
| 386 board, BIOS 07/01/91 | SiS Rabbit 310/320/330 | Intel DX4-100 (upgrade) | 64 KB | DRAM CAS wait 0 | 24021 | 41911 | 13633 | no difference | sis-rabbit-386-dx4-cas0-mikesg.txt | MikeSG |

MikeSG's reports were posted on VOGONS (https://www.vogons.org/viewtopic.php?t=113462) under CC BY 4.0.
They were retyped from the post; the values are unchanged.
Notes: CAS wait 0 gives +19% reads and +14% copies past the cache on the SiS board. The block table shows the DX4's 16 KB L1 (~95 MB/s) and the 64 KB L2 (~39 MB/s).
