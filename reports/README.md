# Board reports

BOARDRPT reports collected so far. Figures are KB/s for memory past the cache.

**BOARDRPT 1.2 changed the Write and Copy tests.** In 1.1 reports, part of those two tests could still hit the cache, so they can read too high. Compare them only with other 1.1 reports. Read and Dirty bit can be compared across versions. Rows without "v1.2" in the file name are 1.0 or 1.1.

| Board | Chipset | CPU | L2 | Setting | Read | Write | Copy | Dirty bit | File | Source |
|---|---|---|---|---|---|---|---|---|---|---|
| ASUS ISA-386U3 | UMC UM82C481AF/482AF | 386DX-40 | 256 KB | BIOS timing (91h=F8) | 8797 | 23410 | 9357 | none (no altered-bit RAM fitted) | isa-386u3-bios-timing.txt | nzoomed |
| ASUS ISA-386U3 | UMC UM82C481AF/482AF | 386DX-40 | 256 KB | 1 WS fast page, 70 ns (91h=FE, 93h=58) | 11382 | 25412 | 12647 | none | isa-386u3-fast-timing.txt | nzoomed |
| ASUS ISA-386U3 | UMC UM82C481AF/482AF | 386DX-40 | 256 KB | 0 WS, 60 ns (91h=FB, 93h=58) | 12415 | 30649 | 13960 | none | isa-386u3-setting8-60ns.txt | nzoomed |
| ASUS ISA-386U3 | UMC UM82C481AF/482AF | 386DX-40 | 256 KB | BIOS timing, 60 ns (91h=F8) | 8750 | 18602 | 6983 | none | isa-386u3-v1.2-bios-timing-60ns.txt | nzoomed |
| ASUS ISA-386U3 | UMC UM82C481AF/482AF | 386DX-40 | 256 KB | 0 WS, 60 ns (91h=FB, 93h=58) | 12354 | 29876 | 11121 | none | isa-386u3-v1.2-setting8-60ns.txt | nzoomed |
| 386 board, BIOS 07/01/91 | SiS Rabbit 310/320/330 | Intel DX4-100 (upgrade) | 64 KB | DRAM CAS wait 1 | 20154 | 41866 | 12008 | no difference | sis-rabbit-386-dx4-cas1-mikesg.txt | MikeSG |
| 386 board, BIOS 07/01/91 | SiS Rabbit 310/320/330 | Intel DX4-100 (upgrade) | 64 KB | DRAM CAS wait 0 | 24021 | 41911 | 13633 | no difference | sis-rabbit-386-dx4-cas0-mikesg.txt | MikeSG |
| AUVA CAM-33-U0 / CAM-50-U0 | UMC (BIOS ID UMC480A) | 486DX-50 | 256 KB | as set (91h=FC, 93h=D8) | 21197 | 31831 | 12202 | WORKS | auva-cam-umc480-486dx50-piotruu.txt | PiotrUU |
| Chicony CH-486-33A or similar | OPTi (BIOS ID OPWB) | 486DX-33 | 256 KB | as set | 12776 | 31851 | 7842 | WORKS | chicony-ch-486-33a-opti-486dx33-piotruu.txt | PiotrUU |
| Unicorn ENDAT-486PL | SiS 496 | Intel DX4-120 | 128 KB | as set, 40 MHz bus, EDO | 40511 | 37813 | 15581 | no difference | unicorn-endat-486pl-sis496-dx4-120-red-ray.txt | red-ray |

MikeSG's reports were posted on VOGONS (https://www.vogons.org/viewtopic.php?t=113462) under CC BY 4.0.
They were retyped from the post; the values are unchanged.
Notes: CAS wait 0 gives +19% reads and +14% copies past the cache on the SiS board. The block table shows the DX4's 16 KB L1 (~95 MB/s) and the 64 KB L2 (~39 MB/s).
PiotrUU's two reports were attached to the same thread and marked public domain. Their text was copied from the attachments.
red-ray's report is from the same thread.
red-ray also read this board's PCI chipset registers with their own program SIV: unicorn-endat-486pl-sis496-pci-registers-red-ray.txt, published with their permission. They show the L2 cache set to write-through, which explains "no difference" in the dirty bit column.
