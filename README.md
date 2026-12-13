# RetroZen AGA CameraLink A4000D · ALFA 1.0 / E01

**Prototyp do testów · Engineering prototype.** Adapter do slotu Video 36+54 płyty córki Amigi 4000 Desktop Rev.B. Krótka wewnętrzna taśma FFC łączy adapter z 15-stykowym gniazdem CAMERA Raspberry Pi 3A+ na PiStorm4000. Docelowo ekran natywny AGA i RTG są dostępne przez HDMI Raspberry Pi. Obraz w torze AGA to PAL 720 × 576p50, RGB565 (65 536 kolorów). Sprzętowy odbiór i przełączanie pod Emu68 wymagają testu.

**Pierwsze uruchomienie.** Czterowarstwowe PCB przeszło kontrolę KiCad. Przed zamówieniem prototypu uzgodnij stackup dla par 100 Ω i parametry obróbki palców z wykonawcą oraz sprawdź raport pełnej kompilacji dla wskazanego MAX 10. Szczegóły w instrukcji stanowiskowej.

| Zawartość | Plik / katalog |
|---|---|
| Projekt KiCad 10.0.8, pięć arkuszy i strona główna | KiCad/AGA_CameraLink_A4000D_E01.kicad_pro |
| Schemat do przeglądu, pełny BOM, pinout slotu, FPGA i FFC | Dokumentacja |
| Gerbery czterech warstw i wiercenia do wyceny i przeglądu DFM | Fabrication/CameraLink_E01_DFM.zip |
| Gotowy model złożenia STEP, dwa widoki i baza mechaniczna śledzia M02 | Mechanika |
| Projekt Quartus, RTL, testy i instrukcje kompilacji | FPGA/Quartus |
| Profil odbioru Emu68 na Pi, źródło nakładki i skompilowany DTBO | Emu68 |
| Raporty pinów, symulacji, ERC i DRC | Testy |

## Jak płynie obraz

1. Cztery bufory SN74LVC541A odbierają cyfrowe RGB i sygnały czasowe slotu A4000D. MAX 10 przechwytuje 24 bity AGA i zapisuje je w SDRAM. Zasilanie pochodzi z 5 V slotu.
2. W trybie HiRes bez przeplotu odczyt podwaja linie. W HiRes Interlace kontroler składa kolejne kompletne pole parzyste i nieparzyste w jedną ramkę (weave) i zmienia stronę pamięci podczas wygaszania. Daje to 50 odświeżeń wyjścia na sekundę, z 25 parami pól na sekundę. Ruch pomiędzy polami może pozostawiać grzebienie. Szerokość okna odczytu odpowiada PAL HiRes. Pełne próbkowanie SuperHiRes, NTSC i tryby wielosynchronizacyjne są poza profilem E01.
3. Dwa układy 74LVC574 odtwarzają 24 przewody równoległego wejścia Toshiby. U3 TC358748XBG wysyła RGB565 na CSI-2 D0, VC0, DT 0x22, 1440 bajtów na linię. Profil inicjalizacji zakłada 540 Mb/s. Sterowanie I²C mostka jest lokalne.
4. J3 to TE 1-84952-5, 15 styków, raster 1,0 mm, styk dolny. Zastosuj kabel zapewniający pin 1↔1 i 15↔15 po zamknięciu obu zatrzasków. Cztery masy przeplatają zegar i dane. Pin 15 Pi jest wejściem detekcji obecności przez rezystor i MOSFET. Nie zasila karty. Użycie gniazda CAMERA pozostawia złącze GPIO Pi do dyspozycji PiStorm4000.

## Wyniki i warunki uruchomienia

KiCad 10.0.8 zgłosił **0 problemów ERC, 0 naruszeń DRC, 0 niepołączonych pozycji i 0 rozbieżności schemat–PCB**. Zweryfikowano 87 przypisań QSF i zgodność par CSI z kulkami U3 i J3. Testy cyfrowe porównały po **414 720 pikseli** na wejściu równoległym mostka dla PAL HiRes i HiRes Interlace. Sprawdzono adresowanie SDRAM, odświeżanie i 29 zapisów I²C, powtórzenie po NACK i wyłączenie po utracie detekcji Pi. Profil odbiornika przeszedł próbę scalenia drzewa urządzeń na komputerze.

Do zamknięcia prototypu pozostają Fitter i TimeQuest w Quartusie, potwierdzenie profilu rejestrów i przypisania bitów równoległych na TC358748XBG, pomiar zasilania oraz odbiór pasów i rzeczywistej AGA na Pi 3A+. Pierwsze uruchomienie obejmuje również test HiRes Interlace, kilku zimnych startów i przejść między ekranem RTG i natywnym. Dołączony plik DTBO konfiguruje Pi. Wsad SOF/POF trzeba zbudować dla FPGA.

W pozycji U2 przewidziano **MT48LC4M16A2P-75:G, 54 piny, 8 MiB SDR SDRAM**. Pamięć ze zdjęcia opisana „4LC4M16R6 / TG -5” jest 50-pinową EDO DRAM i wymaga innego kontrolera i footprintu.

[Próba stanowiskowa PL/EN](Dokumentacja/Uruchomienie_PL_EN.md) · [Konfiguracja Emu68 PL/EN](Emu68/README_PL_EN.md) · [Budowa i testy FPGA PL/EN](FPGA/Quartus/README_PL_EN.md)

## English

CameraLink fits the 36+54-contact A4000D Rev.B video slot and connects internally to the Raspberry Pi 3A+ 15-pin CAMERA port. The design combines native AGA capture, SDRAM field storage and a real Toshiba CSI-2 transmitter. RTG and native display share the Pi's HDMI output once the Emu68 receiver is validated. The accelerator GPIO header stays available to PiStorm. The adapter runs from the Amiga slot. Camera pin 15 senses Pi power through a high-impedance network. Check end-to-end pin numbers before powering the ribbon.

The MAX 10 captures RGB888, line-doubles standard PAL and weaves paired interlaced fields. RGB565 720 × 576p50 is the initial one-data-lane CSI-2 profile. Weave suits static Workbench text and may show combing on motion. Native SuperHiRes sampling, NTSC and multiscan require a different capture profile. U2 takes a 54-pin synchronous 4M × 16 SDRAM.

The native KiCad files, schematic PDF, pin maps, BOM, four-layer fabrication review archive, mechanical STEP assembly, renders, Quartus sources, repeatable digital simulations and Emu68 DT overlay are included. ERC, DRC, unrouted-item and schematic parity counts are zero. Tests checked 414,720 pixels at the parallel transmitter pins for each of two PAL modes and exercised SDRAM, reset and I²C. The overlay was applied to a test device tree. Physical CSI lock, native/RTG switching, bridge input alignment and power sequencing remain bench tests. Obtain a successful FPGA fit and post-fit timing report, and review the actual controlled-impedance stackup before releasing fabrication. Mechanical datums from M02 were checked on the previous card. Verify ribbon clearance in the installed PiStorm assembly.

RetroZen · www.retrozen.pl · Projekt opracowany we współpracy z AI / Developed with AI assistance. Reference projects and authors are credited in the bench guide.
