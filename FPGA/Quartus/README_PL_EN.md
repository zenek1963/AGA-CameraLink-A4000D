# MAX 10 · Quartus Prime Lite

## Polski

Wymagany jest Quartus Prime Lite z obsługą MAX 10, np. 19.1 z pakietem MAX 10. Projekt `cameralink.qpf` wybiera układ 10M08SAE144C8G. Na Linuksie dodaj katalog `quartus/bin` do PATH i uruchom `bash build.sh`. W GUI otwórz QPF i wybierz **Processing → Start Compilation**. Skrypt tworzy `cameralink_reports.zip` z wersją narzędzi, logiem i dostępnymi raportami, także po błędzie.

Do przeglądu przekaż plik ZIP i wynik kompilacji dla tej samej wersji źródeł. Sprawdź Fitter, wykorzystanie EAB/PLL, wszystkie 87 wyprowadzeń względem tabeli, ostrzeżenia dotyczące portów i pętli oraz raporty TimeQuest (setup, hold, recovery/removal, unconstrained paths, zgodność zegarów pochodnych). Opóźnienia SDRAM i sygnałów AGA w SDC są założeniami do pomiaru. Generowane zegary wyjściowe i wielokrawędziowy interfejs zatrzasków wymagają kontroli po rozmieszczeniu. Na pierwszą próbę po sprawdzeniu raportów załaduj wynikowy SOF przez J4 i USB-Blaster. POF do trwałego zapisu wymaga osobnego sprawdzenia konfiguracji pamięci wewnętrznej MAX 10. Archiwum E01 zawiera źródła.

Domyślnie aktywny jest obraz AGA. Do diagnozy mostka ustaw parametr najwyższego poziomu `COLOR_BARS=1` i ponownie skompiluj. `PACKED_PD=0` podaje znaczące bity każdego kanału na starsze linie każdego bajtu 24-bitowej magistrali Toshiby. Wariant diagnostyczny `PACKED_PD=1` ustawia RGB565 na PD15…0. Rozstrzygnij wariant na oryginalnym TC358748, mierząc wzorzec białego, czerwonego, zielonego i niebieskiego oraz porównując słowa RGB565 w buforze odbiornika.

Symulację odtworzysz przez `bash sim/test.sh` (Icarus Verilog, Verilator 5, make, kompilator C++). Model SDRAM i model celu I²C pracują razem z RTL. Pełny test porównuje słowa na pinach równoległych przed Toshibą. Analogowy D-PHY, pakiety wytworzone przez rzeczywisty mostek i odbiór przez Emu68 wymagają sprzętu.

## English

Add a MAX 10-enabled Quartus Prime Lite installation to PATH, then run `bash build.sh` or compile the QPF in the GUI. Inspect the Fitter pin table against the CSV, embedded memory and PLL usage, clock transfers, setup/hold and unconstrained paths. The source interface delays are provisional. Return `cameralink_reports.zip` and the matching build identification. Start a hardware trial with the volatile SOF over J4 only after timing and electrical review. Nonvolatile programming needs a verified MAX 10 configuration image.

Run `bash sim/test.sh` with Icarus, Verilator 5, make and C++. To isolate the transmitter, rebuild with top-level parameter COLOR_BARS=1. Compare captured RGB565 values while checking the parallel alignment (PACKED_PD), pixel byte order, reset, and D-PHY lane lock. The supplied simulations stop at the physical bridge's parallel input.
