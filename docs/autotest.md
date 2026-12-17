# Autotest: einzelne Suiten

```powershell
.\tools\autotest.ps1 default -Suite racks             # nur diese Suite
.\tools\autotest.ps1 default -Suite racks,relayPortable
.\tools\autotest.ps1 default                          # alle, einmal vor einem PR
```

Die Suiten laufen immer in der Reihenfolge aus `description.ext`, und der Spieler bleibt dabei derselbe. Eine Suite darf sich deshalb nicht darauf verlassen, dass eine frühere ihm einen Rucksack, ein Funkgerät oder einen Ort gegeben hat. So war es bei `racks` bis zum 16.12.2026: allein gestartet bekam der Spieler keine Funkgeräte.

## Wer läuft allein?

Nur was allein gelaufen ist, gilt als belegt. Nach dem Code geprüft heißt: die Suite richtet den Spieler selbst ein, ist aber noch nicht allein gelaufen.

| Suite | Stand |
|---|---|
| `racks` | allein gelaufen am 16.12.2026 (7e4455c, 17 von 17) |
| `relayPortable` | allein gelaufen am 16.12.2026 (d2b58b2, 27 von 27) |
| `stations` | richtet den Spieler selbst ein, braucht Funktionen aus `racks` und `relaySignal`, noch nicht allein gelaufen |
| `relayTowers` | richtet den Spieler selbst ein, braucht Funktionen aus `racks` und `relaySignal`, noch nicht gelaufen |
| `acreFoundations`, `relaySignal`, `relayChains`, `relayObjects`, `debugHud` | geben dem Spieler einen Rucksack, wenn er keinen hat. Ob ein vorhandener Platz hat, prüfen sie nicht |
| `babelFeedback`, `babelZeus`, `debugCoverage`, `example` | brauchen keinen Rucksack |

Wenn eine Suite allein durchgelaufen ist: Stand hier eintragen, mit Datum.

## Wann eine Suite abbricht

- Nach einem Skriptfehler während eines Tests, auch aus einer anderen Mod.
- Wenn ein Test `autotest_endSuite = "Grund"` setzt, weil etwas fehlt, das die nächsten Tests brauchen.

Der laufende Test gilt dann als fehlgeschlagen, die übrigen der Suite als nicht gelaufen. Die nächste Suite startet, und das Spiel schließt sich am Ende von selbst.
