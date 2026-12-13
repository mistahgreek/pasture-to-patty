# Pasture to Patty

[Download for Windows x64](https://github.com/mistahgreek/pasture-to-patty/releases/latest/download/PastureToPatty.exe) · [Releases and checksums](https://github.com/mistahgreek/pasture-to-patty/releases) · [Ελληνικά](#ελληνικά)

Run a burger shop in Thessaloniki, grow the food, raise the cattle and open two more branches. **Pasture to Patty** is an original single-player 3D business game in English and Greek. One EXE, no installer, no account, no network required.

![The lunchtime rush in Ladadika](docs/restaurant.png)

## First shift

1. Run `PastureToPatty.exe` and choose **New business**. Service runs 11:00–23:00. Set a meal price and choose which rush to staff most heavily.
2. Keep your grill, prep bench and till close together. Click **Edit floor plan**, choose equipment, rotate with **R**, then click a free tile. Selling the only till stops service.
3. Sow maize for cattle or potatoes for fries. Irrigate in summer. Harvest before quality declines. A herd needs grain even when restaurant restocking is disabled.
4. Process animals from 500 kg average live weight. Refrigerated deliveries take three days. The supply buttons buy emergency stock immediately.
5. Check **Books** for monthly profit, waste, purchases and cash. Payroll, fees and fixed expenses settle at midnight. Prices include food VAT; reserved VAT is not spendable. Costs and profits are estimates, not financial advice.

Keep **all three shops and the group profitable for three consecutive full months**. Continue playing after winning. If cash falls below −€5,000, the business fails. Borrowing is limited to €80,000. An automatic supplier order can take you into overdraft.

**Controls:** 1–4 switch locations, Space pauses, right-drag orbits, middle-drag pans, wheel zooms, Home resets the camera, Esc returns to the menu, F5 saves. **Next event** stops at milestones such as harvest, delivery or the monthly close. Scroll longer management panels.

Three daily autosaves rotate separately from the manual slot. **Load latest** skips damaged saves; **Load manual** restores your explicit save. Local data: `%APPDATA%\Godot\app_userdata\Pasture to Patty`. Keep a manual save before starting a new business. Windows may show a SmartScreen warning because this community build is unsigned. Compare `Get-FileHash .\PastureToPatty.exe` with the release SHA-256.

## Ελληνικά

[Λήψη για Windows 64-bit](https://github.com/mistahgreek/pasture-to-patty/releases/latest/download/PastureToPatty.exe)

Άνοιξε το `PastureToPatty.exe` και επίλεξε **Ελληνικά** και μετά **Νέα επιχείρηση**. Δεν χρειάζεται εγκατάσταση, λογαριασμός ή σύνδεση στο διαδίκτυο.

![Η φάρμα και οι καλλιέργειες](docs/farm-el.png)

- Ξεκινάς στα Λαδάδικα. Το εστιατόριο ανοίγει στις 11:00 και κλείνει στις 23:00. Όρισε τιμή και βάρδια. Κράτησε ταμείο, πάγκο και σχάρα κοντά για γρηγορότερο σέρβις.
- Καλλιέργησε καλαμπόκι για ζωοτροφή και πατάτες για το μενού. Πότιζε το καλοκαίρι και μάζευε τη σοδειά μόλις ωριμάσει. Η επιπλέον ψύξη περιορίζει τη φύρα.
- Από μέσο βάρος 500 kg μπορείς να στείλεις ζώα για επεξεργασία. Η παράδοση διαρκεί τρεις ημέρες. Για ελλείψεις αγόρασε άμεσα υλικά.
- Στα κεντρικά διαχειρίζεσαι δάνεια, συμβάσεις, διαφήμιση και επέκταση. Τα βιβλία ξεχωρίζουν κέρδος, ταμείο και ΦΠΑ. Τα έξοδα ημέρας χρεώνονται τα μεσάνυχτα.
- Στόχος: τρία κερδοφόρα καταστήματα και συνολικό κέρδος για τρεις πλήρεις διαδοχικούς μήνες. Κάτω από −5.000 € έρχεται η χρεοκοπία.

**Χειρισμός:** 1–4 αλλαγή χώρου, Space παύση, δεξί κουμπί περιστροφή, μεσαίο κουμπί μετακίνηση, ροδέλα ζουμ, Home επαναφορά, R περιστροφή εξοπλισμού, Esc μενού, F5 αποθήκευση. Υπάρχουν τρεις αυτόματες καθημερινές αποθηκεύσεις και μία χειροκίνητη. Το αρχείο δεν έχει ψηφιακή υπογραφή και τα Windows ενδέχεται να εμφανίσουν προειδοποίηση.

## Simulation and development

The [Greek scenario](data/economy_gr.json) separates reference data from gameplay assumptions. [Sources and units](docs/sources.md) cover crop yields, wages, VAT and carcass prices. This is a stylized operating model: animals share a cohort average, processing is outsourced, store walking distance is estimated, and profit excludes depreciation and corporate income tax.

Windows developers need Python 3.11+, Git and an authenticated GitHub CLI. From the repository root:

```powershell
python tools/build.py --setup
```

This downloads Godot 4.8 Standard and the export templates into `../ptp-tools`, verifies SHA-256, imports assets, runs the economy and UI checks, exports the embedded Windows executable, then runs it from a temporary folder on its own. The graphical smoke test opens a game window and writes test screenshots to the local game data folder. Run `python tools/build.py` for subsequent builds. The audio generator is optional: `python tools/make_audio.py`.

Maintainers: push a clean tested commit and version tag first. `python tools/release.py v1.0.0 ([Environment]::GetFolderPath('DesktopDirectory'))` (substitute the new version in PowerShell) checks the remote tag, rebuilds and tests it, publishes the EXE and checksum on GitHub Releases, downloads the published binary, then replaces only `PastureToPatty.exe` in the specified folder after SHA-256 verification. Do not commit a binary or save data.

Code: [MIT](LICENSE). Original visual art and audio: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See [credits](NOTICE.md) and the in-game Credits screen for dependency licenses.
