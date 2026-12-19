# MemoryST — Copy-Paste Storage Forensics & Lab Benchmark

[English](#english) | [Русский](#русский)

---

<a name="english"></a>
## English

**MemoryST** is a standalone, zero-dependency storage diagnostic and forensic tool for Windows (NVMe, SATA SSD, HDD, and USB enclosures), built with PowerShell and inline C# (WinAPI).

It runs **without third-party binaries (`.exe` / `.dll`)**, **without internet access**, and strictly in **100% Read-Only mode** — writing zero bytes to your drives and consuming zero NAND endurance (`TBW`).

### Key Features

* **Hardware & Silicon Identification (NVMe / SATA / USB-SAT):** Detects controller ASICs (Phison, Silicon Motion, Maxio, InnoGrit, Realtek, Samsung, WD/SanDisk, SK Hynix), firmware architecture, DRAM/HMB cache size, and NAND flash type (**3D TLC** vs **QLC**).
* **Anti-Fake & Anti-Refurb Forensics:**
  * Verifies true physical capacity against claimed model capacity (`FAKE CAPACITY`).
  * Cross-checks brand claims against hardware `PCI VEN_ID` and `IEEE OUI`.
  * Detects looped fake flash (`FAKE LOOP`) and zero-filled dummy sectors (`ZERO-FILL`).
  * Compares S.M.A.R.T. Power-On Hours against hidden controller self-test logs (`Log 0x06`) to catch reset/tampered usage hours (`TAMPERED HOURS`).
* **Multi-Profile Read Benchmark & Write Forecast:** Measures sequential throughput across 4 profiles (`128K Q16`, `512K Q8`, `1M Q4`, `1M Q1`), random `RND4K` (`Q32` & `Q1`), and estimates dynamic SLC cache size and post-cache write speeds.
* **512-Zone Deep Surface Scan:** Maps read latency across 512 LBA zones, calculates `P99 Latency`, Surface Stability %, HDD full-stroke mechanical seek (`Butterfly Seek`), and live thermal telemetry (`Start / Peak / End`).

### Buyer Grade Scale

| Grade | Meaning |
| :---: | :--- |
| **`EX`** | **Extreme / Flagship:** Top-tier `Tier 1` NVMe (8-channel + dedicated DRAM + 3D TLC), 0 warnings, health ≥ 90%. |
| **`S`** | **Superior:** Strong mid-range `Tier 2` NVMe (large HMB + 3D TLC), 0 warnings, health ≥ 90%. |
| **`A`** | **Approved:** Healthy entry-level `Tier 3` NVMe (3D TLC), as well as healthy SATA SSDs and HDDs. |
| **`B`** | **Basic / Minor Warn:** QLC NAND drives (`Tier 4`), or healthy drives with 1 minor warning (e.g., ≥ 85% full, thermal spike). |
| **`C`** | **Caution:** 2 or more minor warnings, or heavy wear (< 50% health). |
| **`F`** | **Fail:** Bad sectors, read errors, critical overheating, tampered hours, or counterfeit hardware. |

### How to Run

#### Option 1: Copy-Paste into Terminal (Fastest)
1. Open **`MemoryST.ps1`** in this repository and click **Copy raw file** (top-right corner of the file view).
2. Open **PowerShell as Administrator**.
3. Paste (`Ctrl+V`) and press `Enter`.

#### Option 2: Run from Disk
```powershell
powershell -ExecutionPolicy Bypass -File .\MemoryST.ps1
```

### Safety & Read-Only Guarantee
* Uses strictly read-only I/O (`ReadFile` and `DeviceIoControl` for Identify/S.M.A.R.T. queries).
* Contains zero write calls (`WriteFile`), zero volume locks, and zero vendor-specific service/flashing commands.

---

<a name="русский"></a>
## Русский

**MemoryST** — автономный диагностический инструмент для Windows (NVMe, SATA SSD, HDD, USB-накопители), написанный на PowerShell + встроенном C# (WinAPI). 

Работает **без установки сторонних утилит (`.exe` / `.dll`)**, **без доступа в интернет** и строго в режиме **100% Read-Only** (не записывает ни одного байта на диск и не расходует ресурс ячеек).

### Что умеет скрипт

* **Аппаратный паспорт и кремний (NVMe / SATA / USB-SAT):** определяет контроллер (Phison, Silicon Motion, Maxio, InnoGrit, Realtek, Samsung, WD/SanDisk, SK Hynix), архитектуру прошивки, буфер (DRAM / HMB) и тип кристаллов (**3D TLC** против **QLC**).
* **Защита от подделок и перебитых б/у дисков (Anti-Fake / Anti-Refurb):**
  * Сверяет заявленный объём с реальным (`FAKE CAPACITY`).
  * Проверяет подлинность бренда по `PCI VEN_ID` и `IEEE OUI`.
  * Ищет закольцованные блоки (`FAKE LOOP`) и нулевые пустышки (`ZERO-FILL`).
  * Сверяет часы работы S.M.A.R.T. со скрытым журналом самотестирования (`Log 0x06`), выявляя скрученный пробег (`TAMPERED HOURS`).
* **Лабораторный бенчмарк чтения и прогноз записи:** замеряет линейную скорость по 4 профилям (`128K Q16`, `512K Q8`, `1M Q4`, `1M Q1`), случайный доступ `RND4K` (`Q32` и `Q1`) и рассчитывает объём динамического SLC-кэша.
* **512-зонный рентген поверхности:** строит карту задержек по всей площади накопителя, считает `P99 Latency`, стабильность поверхности, тест механики головок HDD (`Butterfly Seek`) и отслеживает нагрев (`Start / Peak / End`).

### Шкала итоговых оценок (Buyer Grade)

| Оценка | Значение |
| :---: | :--- |
| **`EX`** | **Extreme / Flagship:** топовые NVMe `Tier 1` (8 каналов + DRAM-буфер + 3D TLC), без замечаний, здоровье ≥ 90%. |
| **`S`** | **Superior:** сильные NVMe среднего класса `Tier 2` (крупный HMB + 3D TLC), без замечаний, здоровье ≥ 90%. |
| **`A`** | **Approved:** полностью исправные бюджетные NVMe (`Tier 3` на 3D TLC), а также здоровые SATA SSD и HDD. |
| **`B`** | **Basic / Minor Warn:** диски на памяти QLC (`Tier 4`), либо накопители с одним некритическим замечанием (заполнение ≥ 85%, нагрев и т.д.). |
| **`C`** | **Caution:** 2 и более некритических замечаний или сильный износ ресурса (< 50%). |
| **`F`** | **Fail:** битые сектора, ошибки чтения, перегрев, скрученный пробег или подделка. |

### Как запустить

#### Способ 1: Копипаст в терминал (самый быстрый)
1. Откройте файл **`MemoryST.ps1`** в репозитории и нажмите кнопку **Copy raw file** (иконка копирования в правом верхнем углу).
2. Откройте **PowerShell от имени Администратора**.
3. Вставьте код (`Ctrl+V`) и нажмите `Enter`.

#### Способ 2: Запуск с диска
```powershell
powershell -ExecutionPolicy Bypass -File .\MemoryST.ps1
```

### Безопасность
* Скрипт использует исключительно функции чтения (`ReadFile` и `DeviceIoControl` для получения паспорта/S.M.A.R.T.).
* В коде отсутствуют вызовы записи (`WriteFile`), форматирования или отправки проприетарных команд перевода контроллера в сервисный режим.
