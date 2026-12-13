# Próba stanowiskowa / Bench acceptance

| Etap / Step | Pomiar i kryterium / What to verify |
|---|---|
| 1 · Dokumentacja / Review | Sprawdź bieżący status DRC w README. Przed zamówieniem zatwierdź rysunek obudowy U3, pin A1 i ślad BGA, pole lutownicze, tolerancje i stackup producenta. Review native DRC, Toshiba land pattern and board-house tolerances before releasing artwork. |
| 2 · Taśma / Cable | Odłącz zasilanie Amigi i Pi. Pomierz ciągłość między właściwymi stykami obu złączy, łącznie z 1, 2, 3, 8, 9 i 15. Pin 15 Pi dochodzi do R15. Sprawdź brak zwarć par i szyn do masy. A cable with suitable contact orientation must map J3 pin n to CAMERA pin n. |
| 3 · Szyny / Power | Zacznij bez FFC, z zasilaczem z ograniczeniem prądu na wejściu 5 V prototypu. Sprawdź 3,3 V, zasilanie pomocnicze FPGA, 1,2 V i filtrowane 1,2 V przy U3. Zmierz narastanie, tętnienia, spadki napięć, temperaturę stabilizatorów oraz niski stan RESX bez zasilonego Pi. Verify all rails and reset sequencing under load. |
| 4 · FPGA | Po pozytywnej analizie Quartus załaduj SOF pasów barwnych przez J4. Verify the 27 MHz source and forward clock, latch timing, local I²C at TP5/6 (address 0x0E, ACK to every write) and presence/reset response. |
| 5 · CSI | Ustal z producentem PCB geometrię 100 Ω różnicowo dla rzeczywistego laminatu i odległości do In1. Zweryfikuj rozplot przy BGA i J3, ciągłość płaszczyzny powrotnej, różnice długości i długość taśmy. Na analizatorze sprawdź LP11, wejście w HS, prędkość, FS/FE, VC0, typ 0x22, 1440 bajtów na linię, ECC/CRC i 576 linii. The two signal pairs must be reviewed as differential pairs before fabrication. |
| 6 · Odbiór / Receive | Na Pi 3A+ sprawdź obraz pasów przy 50 Hz i kolejność kanałów. Na kopii systemu wykonaj zimny start, reset, zmianę rozdzielczości RTG i powrót do ekranu AGA. Count missing frames, check pixel order and head-switching. |
| 7 · AGA | Sprawdź PAL LoRes/HiRes, planszę jednoliniową oraz Workbench HiRes Interlace. Zdjęcie obu pól rozstrzyga parzystość. Test interlaced motion separately (weave can show combing) and check the position of the sampled window, screen edges and visible overscan. Record board serial, host revision, SD image, firmware hash, FFC length, monitor and results. |

Obrys mechaniczny przyjęto z M02. J1 ma ustaloną odległość 32 mm do krawędzi przy śledziu. Dla tej odmiany sprawdź jeszcze miejsce na zagięcie FFC, położenie zatrzasku J3 i drogę taśmy do Raspberry Pi zamontowanego na PiStorm4000. Model poprzedniego śledzia M02 jest wzorcem montażu i zachowuje jego otwór HDMI. CameraLink sends video internally to the Pi. The legacy bracket opening can remain unused.

## Źródła / Sources

- [A4000D · wyjściowy projekt RetroZen E06 / source design](https://github.com/zenek1963/AGA-ScanDoubler-4000-HDMI)
- [Toshiba TC358748XBG · opis i dokumentacja producenta](https://toshiba.semicon-storage.com/ap-en/semiconductor/product/interface-bridge-ics-for-mobile-peripheral-devices/camera-interface-bridge-ics/detail.TC358748XBG.html)
- [Raspberry Pi · Camera hardware specifications and pinout](https://www.raspberrypi.com/documentation/accessories/camera.html)
- [TE Connectivity · 1-84952-5](https://www.te.com/en/product-1-84952-5.html)
- [Linux · tc358746.c · powiązana rodzina / sibling bridge register reference](https://github.com/torvalds/linux/blob/master/drivers/media/i2c/tc358746.c)
- [Framethrower Denise · Claude Schwarz et al. · format odniesienia / reference CSI stream](https://github.com/PiStorm/Framethrower_Denise)
- [Emu68 · Michal Schulz · receiver source](https://github.com/michalsc/unicam.resource)
