# Raspberry Pi 3A+ · Emu68 Unicam

## Polski

E01 wysyła obraz na VC0 jedną linią D0, z zegarem nieciągłym, formatem CSI-2 0x22 (RGB565), 720 × 576 przy 50 Hz. Układ Toshiba konfiguruje MAX 10. Użyj na próbę kopii karty SD z wersją Emu68, która dostarcza nakładkę `unicam`, i zgodnej z tym samym wydaniem wersji VideoCore.card. Sprawdź najpierw, czy RTG działa na tej kopii. Starsze wydania działające wyłącznie przez `cmdline.txt` potrzebują osobnej integracji.

Skopiuj `retrozen-cameralink.dtbo` obok pliku `unicam.dtbo` w katalogu nakładek używanym przez Twoją konfigurację startową. W używanym przez Pi pliku `config.txt` dodaj poniższe wiersze w tej kolejności. Jeśli pierwszy wiersz już tam jest, wystarczy go zachować i dopisać drugi. Rozpocznij od monitora obsługującego 50 Hz i wzorca pasów barwnych w FPGA.

```ini
dtoverlay=unicam,boot
dtoverlay=retrozen-cameralink
```

Pierwszy wiersz tworzy węzeł odbiornika i ustawia jego skalowanie. Drugi wybiera w tym węźle profil RGB565 i rozmiar ramki. Typ 2 to lokalny identyfikator eksperymentalny. W sprawdzonej wersji unicam.resource (c87a8482) pozwala przejść do UnicamStart bez zapisu do rejestrów RGA Framethrowera i bez konfiguracji mostka C790. Komunikat diagnostyczny tej wersji może mimo to pokazać „C790”. Zmiana skali i przejście obrazu AGA → RTG → AGA, kolejność kolorów oraz zachowanie po zimnym starcie wymagają próby na docelowej wersji Caffeine/Emu68. Zachowaj oryginalny plik konfiguracyjny do powrotu.

## English

Start with a spare copy of the PiStorm SD card, a working RTG configuration and an Emu68 release that ships the upstream unicam overlay. Use the VideoCore.card build paired with that release. Place the supplied CameraLink DTBO beside the stock unicam DTBO and add both lines above to the active config.txt in that order. Select a 50 Hz display for PAL. The second overlay keeps upstream scaling properties and selects a self-configuring single-lane, VC0 RGB565 source at 720 × 576. Type 2 is private to this experiment. At resource revision c87a8482 it skips both Framethrower RGA and C790 I²C setup. Firmware using different type handling needs review. Verify boot, RGB order and native/RTG switching on hardware. Older cmdline-only releases need integration appropriate to their receiver. Restore the original config.txt to revert.

Rebuild the DTBO with `dtc -@ -I dts -O dtb -o retrozen-cameralink.dtbo retrozen-cameralink.dts`. The shipped binary was overlaid on a test device tree with fdtoverlay and its properties checked with fdtget. Acceptance on a physical Pi is pending.

[Emu68 release and VideoCore pairing](https://github.com/michalsc/Emu68/releases) · [Unicam receiver initialization at the reviewed revision](https://github.com/michalsc/unicam.resource/blob/c87a84825a059094e77f21af1b4a50ba04d46ec6/src/init.c) · [Reference native passthrough project](https://github.com/PiStorm/Framethrower_Denise)
