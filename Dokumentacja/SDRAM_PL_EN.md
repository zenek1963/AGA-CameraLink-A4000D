# U2 · SDRAM 8 MiB

| Parametr / Parameter | Wartość / Value |
|---|---|
| U2 | Micron MT48LC4M16A2P-75:G |
| Alternatywa o zgodnym pinoucie / Pin-compatible alternative | ISSI IS42S16400N-7TL |
| Interfejs / Interface | SDR SDRAM ×16, LVTTL 3.3 V |
| Obudowa / Package | TSOP-II-54, 22.2 × 10.16 mm, pitch 0.8 mm |
| Organizacja / Organization | 4 banks × 4,096 rows × 256 columns × 16 bits |
| Bufory RGB888 / RGB888 buffers | 2 × 720 × 576 × 3 B = 2,488,320 B |
| Zasilanie i masa / Supply and ground | VDD/VDDQ 1, 3, 9, 14, 27, 43, 49 · VSS/VSSQ 6, 12, 28, 41, 46, 52, 54 |
| NC | 36, 40 |

## Polski

W E04 sprawdzono 54 wyprowadzenia wersji ×16 w notach Microna i ISSI. Przy każdym z siedmiu wyprowadzeń zasilania U2 umieszczono 100 nF. Wyprowadzenia VSS i VSSQ mają oddzielne przelotki do masy na L2. W E05 wszystkie 38 sygnałów połączono z U1, a regulator U4 zasila szynę 3,3 V. Zegar, timingi, odświeżanie i przepustowość przy jednoczesnym zapisie i odczycie wymagają weryfikacji dla wybranego układu i trybu obrazu.

**Dla testerów.** Przed montażem sprawdź pełne oznaczenie i liczbę wyprowadzeń. Micron **MT4LC4M16R6TG-5** to 8 MiB pamięci EDO, 3,3 V, z 50 wyprowadzeniami i czasem dostępu 50 ns. Ma inny pinout i protokół sterowania. Do U2 pasuje 54-pinowy SDRAM wskazany w tabeli.

## English

The Micron and ISSI ×16 TSOP pin diagrams were compared at all 54 positions. Each of the seven supply pins has a local 100 nF capacitor. Ground pins have individual vias to L2. The schematic and layout agree on all 38 signal names. E05 routes the 38 signals to U1 and supplies the rail from regulator U4. Memory clock, timings, refresh and sustained simultaneous capture/display bandwidth still require verification for the selected device and video mode.

**For testers.** Check the complete part number and lead count before assembly. The Micron **MT4LC4M16R6TG-5** is a 3.3 V, 50-pin, 8 MiB EDO DRAM with 50 ns access time. Its footprint and control protocol differ from U2. Fit the documented 54-pin SDR SDRAM listed above.

[Micron SDR SDRAM · x16 pin assignment](https://resources.ampheo.com/static/datasheets/micron-technology-inc/mt48lc4m16a2p-6-gtr.pdf#page=12) · [ISSI IS42S16400N](https://www.issi.com/WW/pdf/42-45S16400N.pdf) · [Micron EDO DRAM](https://docs.rs-online.com/50ae/0900766b80028af5.pdf) · [54-pin comparison](U2_pinout.csv)

[Mapowanie MAX 10 / MAX 10 mapping](MAX10_QSF.csv) · [Zasilanie / Power](Schemat_E01.pdf)
