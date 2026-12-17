# MP-Test: Relais, Babel-Feedback, Lautsprecher

Die Mission `.hemtt\missions\mptest.Altis` testet, was der unbeaufsichtigte SP-Autotest nicht kann: Dedicated Server, mehrere Spieler, JIP, Zeus, echtes Gelände, TeamSpeak. Jeder Test, für den man Spieler braucht, ist im Spiel eine Aufgabe (Karte > Aufgaben). Die Mission schreibt automatische Messungen und jede Markierung mit dem Tag `[ACREX_MPTEST]` ins RPT. `tools\mptest-report.ps1` führt die RPTs von Server und Clients zusammen.

Die Mission gehört nicht zur Mod: nichts davon liegt in `addons\`.

## Benötigte Mods

Auf Server und allen Clients:

- CBA_A3, ACRE2, ACE3, ZEN (Zeus Enhanced)
- ACRE Extended mit `acrex_relay` und `acrex_babel_feedback` (Build aus dem Branch, der getestet wird)
- für B03 (Sprache im Funk) und B04 (Sprechblase hinter einer Wand): ein Build mit PR #15. Ohne ihn fehlen diese beiden Aufgaben.

Für B01 und L01 (alles, was man hören muss): TeamSpeak 3 mit dem ACRE2-Plugin, alle auf demselben TeamSpeak-Server.

## Starten

### Singleplayer / Editor

```powershell
hemtt launch default mptest
```

Öffnet die Mission im Editor; mit "Spielen" startet die Vorschau. Alle automatischen Checks laufen auch hier (Server und Spieler in einem).

### Listen Server

1. `hemtt launch default mptest`, im Editor "Mehrspieler spielen" - oder die PBO aus `tools\mptest-pack.ps1` nach `<Arma 3>\MPMissions` kopieren und über "Mehrspieler > Host" starten.
2. Mitspieler joinen mit derselben Modliste.

### Dedicated Server

```powershell
.\tools\mptest-pack.ps1                                      # schreibt .hemttout\mptest.Altis.pbo
.\tools\mptest-pack.ps1 -Destination D:\A3Server\MPMissions
```

HEMTT 1.24 packt nur Addons (`hemtt utils pbo` kennt nur inspect, extract und unpack), deshalb schreibt das Skript die PBO selbst und prüft sie mit `hemtt utils pbo inspect`.

Die PBO in den Ordner `MPMissions` des Servers kopieren, den Server mit denselben Mods starten und die Mission per `#missions` wählen oder in der `server.cfg` eintragen:

```
class Missions {
    class MPTest {
        template = "mptest.Altis";
        difficulty = "Custom";
    };
};
```

Für R09 (Racks warten auf den ersten Spieler) den Server ein bis zwei Minuten ohne Spieler laufen lassen (`persistent = 1;` und `autoInit = 1;` in der `server.cfg`, sonst startet die Mission erst mit dem ersten Spieler).

Lobby-Parameter "Automatische Checks beim Start": an (Standard) oder aus.

## Lokaler Test ohne Mitspieler: Dedicated Server und zwei Clients

```powershell
.\tools\mptest-local.ps1             # baut, startet alles, wertet aus, räumt auf
.\tools\mptest-local.ps1 -NoBuild    # nimmt den letzten Build aus .hemttout\build
.\tools\mptest-local.ps1 -KeepOpen   # lässt Server und Clients offen, bis Enter gedrückt wird
.\tools\mptest-local.ps1 -SlowPoints # zusätzlich Funk an Punkten, an denen ACRE2 Sekunden für das direkte Signal braucht
.\tools\mptest-local.ps1 -ZeusView   # zusätzlich die Sprach-Schilder in der Zeus-Ansicht; Client 2 geht am Ende
.\tools\mptest-local.ps1 -RespawnCheck # nur das: kommt das Relais nach einem Respawn oder mit neuem Funkgerät verspätet?
.\tools\mptest-local.ps1 -RelayChain # nur das: die Relaisketten, mit spätem Beitritt von Client 2
.\tools\mptest-local.ps1 -TunedRelay # nur das: Simple und Tuned, ein Relais und eine Kette
.\tools\mptest-local.ps1 -RelayCase  # nur das: der Relais-Koffer (Addon relay_portable), alle Fälle
.\tools\mptest-local.ps1 -RelayCase -Short # davon nur Beitritt, Mastwechsel, Koffer aus der Mission, Funkgerät aus einem Rack
.\tools\mptest-local.ps1 -RelayCase -Cable # davon nur das Kabel zwischen Koffer und Erdspieß
.\tools\mptest-local.ps1 -RelayCase -RelayChain -TunedRelay # die drei in einer Runde, spart zwei Serverstarts
.\tools\mptest-local.ps1 -Racks      # nur das: Radio Station Racks (Addon racks) an einfachen Kisten
.\tools\mptest-local.ps1 -Only station      # etwa 4 Minuten: Tischstation, später Beitritt, Lautsprecher, beide benutzen das Funkgerät, Relais-Modus, die Prüfungen
.\tools\mptest-local.ps1 -Only station,zeusrack # dazu das Zeus-Modul für Racks, Client 2 ist Zeus; geht auch einzeln
.\tools\mptest-local.ps1 -Only towerbox     # etwa 4 Minuten: Anschlusskasten an einem Turm, später Beitritt, zwei Racks, Turm zerstört
.\tools\mptest-local.ps1 -Only caserest     # etwa 8 Minuten: Relais-Koffer, Verbindung darüber, zwei Spieler an einem Koffer, AN/PRC-77 und SEM 70
.\tools\mptest-local.ps1 -Only rackrelay    # etwa 4 Minuten: ein Rack als Relais ohne Ground Spike, gesehen von einem weit entfernten Spieler und einem, der später beitritt
.\tools\mptest-local.ps1 -Only slotlook,use # wenige Minuten, nur diese Fälle: Halterung beim späten Beitritt und nach der Rückkehr, beide benutzen das Funkgerät
.\tools\mptest-local.ps1 -RacksOnly  # kurz, nur Server und ein Client: kommen die Relais-Racks (R09)?
```

Das Skript baut die Mod, startet das installierte Spiel als Dedicated Server (`arma3_x64.exe -server`) und nacheinander zwei Clients. Die Mission läuft dabei mit der Datei `scenario.txt` (`mptest-pack.ps1 -Scenario`): der Server lässt beide Spieler selbst handeln und messen (`fn_scenario.sqf`, `fn_scenarioClient.sqf`). Die Ergebnisse stehen unter den Ids der Checkliste und beginnen mit "2P". Die RPTs aller drei Prozesse und der Bericht liegen danach in `.hemttout\mptest-local\<Zeit>\`.

Voraussetzungen: Steam läuft, Arma und TeamSpeak sind geschlossen, kein lokales Ollama-Modell geladen. Beide Clients nutzen dasselbe Steam-Konto; dafür läuft der Server mit `loopback = 1`, `kickDuplicate = 0` und ohne BattlEye. Von außen kann niemand beitreten. Geschlossen werden nur die Prozesse, die das Skript gestartet hat.

| Id | Geprüft |
|---|---|
| R09 | 60 s leerer Server: keine Racks; Racks nach dem ersten Spieler |
| R01 | Client 2 kommt später dazu und sieht die Liste mit einem vorher per Skript ausgeschalteten Relais und einem vorher ausgeschalteten Rack-Funkgerät |
| R02 | beide Clients sehen dieselben Rack-Funkgeräte |
| R03 | zwei Spieler außer Reichweite erreichen sich nur über das Relais; wie viel später als direkt der Anfang einer Übertragung ankommt |
| R03 "chain" | Relaiskette: mit höchstens einem Relais je Übertragung geht das Signal über das mittlere, mit drei über mehrere, in beide Richtungen mit besserer Qualität. Client 2 kommt dazu, während die Kette schon steht: wie lange seine Karte der Relais braucht, und ob er die Kette nutzt. Mittleres Relais während einer Übertragung aus: auf beiden Clients still; das zählt nur, wenn beide Clients vorher gemessen haben, dass es ohne dieses Relais keinen Weg gibt, sonst steht "condition not met" im Log; ein Relais der Kette wird während einer Übertragung zerstört. Die übrigen Prüfungen bis R06 laufen mit höchstens einem Relais |
| R03 "tuned" | Simple und Tuned: Client 2 sieht beim Beitreten Modus, Kanäle und Frequenzen eines vorher umgestellten Relais. Simple leitet weiter, egal worauf das Funkgerät steht; Tuned ist auf einem anderen Kanal auf beiden Clients still und auf dem Kanal der Spieler in beide Richtungen zu hören. Während einer Übertragung stellt der Sprecher das Relais-Funkgerät um, weg und zurück. Dasselbe mit dem mittleren Relais einer Kette; das zählt nur, wenn es ohne dieses Relais keinen Weg gibt, sonst steht "condition not met" im Log |
| R04 | Rack-Funkgerät aus: Relais für beide aus; wieder an |
| R05 | Turm während einer Übertragung zerstört: für beide aus |
| R06 | dasselbe mit einem Turm, den ein Client erzeugt; danach gelöscht |
| E01 | Aufgaben: eine Antwort von einem Client ändert den Stand auf beiden; Client 2 sieht beim Beitreten den aktuellen Stand |
| R03 mit `-SlowPoints` | früh und am Ende der Runde: je 15 s in beide Richtungen, dann 35 s, in denen Client 2 sich 20 s lang mit 60 m/s bewegt. Jede Lücke nach dem ersten Kontakt und jede direkte Anfrage stehen mit ihrer Länge im Log |
| R03 mit `-RespawnCheck` | Respawn am langsamen Punkt, Respawn an der Basis mit Teleport, nur ein neues PRC-152: je drei Läufe, das Relais muss innerhalb 1 s zu hören sein. Jede direkte Anfrage steht mit den Schätzungen der Relais-Mod im Log |
| B05 mit `-ZeusView` | Schilder der Zeus-Ansicht: Sprache ohne Sprechen gewechselt, Respawn, Spieler geht, Zeus kommt später dazu, normaler Spieler sieht keine |
| R06 mit `-RelayCase` | der Relais-Koffer, siehe unten |
| R08 | sechs weitere Relais, beide senden gleichzeitig: offene Anfragen in der Signal-Warteschlange von ACRE2, ob der direkte Kontakt bleibt |

### Relais-Koffer: `-RelayCase`

Eine eigene Runde nur für das Addon `relay_portable`, ohne den Rest des Szenarios nach dem Beitritt von Client 2. Alle Ergebnisse stehen unter R06 und beginnen mit "2P relay case, <Fall>". Geprüft wird auf dem Server und auf beiden Clients.

| Fall | Geprüft | `-Short` |
|---|---|---|
| 10 | Client 2 kommt dazu, während ein Koffer verbunden ist und sein Mast schon zweimal gewechselt wurde: kennt Rack, Funkgerät, Verbindung und Kabel und sieht das richtige Funkgerät im offenen Koffer; daneben ein geschlossener Koffer aus der Mission mit einem anderen Funkgerät; Kontakt über den Koffer bei geschlossenem Deckel | ja |
| 11 | Mast ab und auf durch beide Clients: der Erdspieß steht danach an derselben Stelle und aufrecht, der Koffer bleibt verbunden; ein abgelegtes Funkgerät, das der andere Spieler einbaut | ja |
| 13 | ein Koffer aus der Mission mit Funkgerät, der beim Start verbunden wird | ja |
| 14 | Senden und Empfangen mit einem Funkgerät, das vorher in einem Rack war, ohne Relais | ja |
| 1-3 | aufstellen, Funkgerät einbauen, dann verbinden | nein |
| 4 | Kontakt nur über den Koffer, nicht ohne ihn | nur für Fall 10 |
| 5 | der Spieler, der das Funkgerät eingebaut hat, geht weg | nein |
| 6 | trennen und wieder verbinden | nein |
| 7, 8 | einpacken mit Funkgerät; Funkgerät ausbauen, solange verbunden ist, dann einpacken | nein |
| 9 | ein verbundener Koffer wird gelöscht | nein |
| 12 | ein Funkgerät, das erst einen Moment alt ist | nein |
| 15 | zwei Spieler an einem Koffer: beide bauen im selben Moment ein Funkgerät ein (eines geht hinein, das andere bleibt bei seinem Spieler), beide benutzen es, einer schließt den Deckel (beide verlieren es), Einpacken mit Funkgerät wird abgelehnt, beide bauen das Funkgerät im selben Moment aus (genau einer bekommt es), beide packen im selben Moment ein (genau ein Koffer) | nein |

`-Only` lässt alles andere weg, auch die Prüfungen beim Start, und nimmt einen oder mehrere Fälle: `slotlook` (welche Halterung sieht ein Spieler im Koffer, der später beitritt, und einer, der beim Wechsel weit weg war und zurückkommt) und `use` (beide benutzen das Funkgerät im offenen Koffer, in vier Lagen, mit dem, was ACRE2 auf beiden Clients dazu sagt). Nach einer Änderung reicht meistens das; die langen Runden kommen einmal vor dem PR.

Geht ein Mastwechsel schief, laufen die Fälle 1 bis 9, 12 und 15 nicht; im Log steht dann "cases 1 to 9, 12 and 15 not run".

`-RelayCase` lässt sich mit `-RelayChain` und `-TunedRelay` kombinieren. Nach dem Beitritt von Client 2 kommen zuerst dessen Prüfungen für Kette und Tuned (der Koffer ist dabei als Relais ausgeschaltet), dann der Koffer, zuletzt der Rest von Kette und Tuned. Das Skript wartet bei so einer Runde bis zu 70 statt 35 Minuten.

`-Cable` prüft nur das Kabel. Die Runde mit allen Fällen enthält dieselben Prüfungen, `-Short` lässt Ruhe, Versetzen und Trennen weg: verbunden mit Mast, Mast ab, Mast auf, Client 2 kommt dazu, 20 s Ruhe am Hang, Koffer um 1,5 m versetzt, getrennt. Auf jeder Maschine muss es genau ein Kabel geben, vom Koffer zum Anschluss des Erdspießes (mit Mast oben). Es muss locker hängen und an beiden Enden gehalten sein. Nach dem Versetzen liegt ein neues Kabel am neuen Ort, nach dem Trennen keines mehr.

`-Short` und `-Cable` wirken nur zusammen mit `-RelayCase`; sind beide angegeben, gilt `-Cable`. Dauer auf dem PC, auf dem der Test entstanden ist, ohne den Build: mit allen Fällen etwa 12 Minuten, mit `-Cable` etwa 5 Minuten.

### Radio Station Racks: `-Racks`

Eine eigene Runde nur für das Addon `racks`, an einfachen Kisten. Alle Ergebnisse stehen unter R06 und beginnen mit "2P racks". Geprüft wird auf dem Server und auf beiden Clients, mit welchen IDs welche Funkgeräte wo sind: keines doppelt, keines verloren.

- Client 2 kommt später dazu, kennt die Plätze und das eingebaute Funkgerät und baut es aus.
- Beide bauen im selben Moment ein Funkgerät in denselben Platz ein, dann beide im selben Moment dasselbe aus, je dreimal.
- Beide füllen im selben Moment je einen Platz.
- Eine Kiste mit zwei Funkgeräten wird gelöscht.
- Client 2 verlässt das Spiel mitten im Ein- und Ausbauen.

Beide Spieler bekommen am Anfang einen leeren Rucksack, egal was sie vorher hatten. Die Runde läuft ohne die Prüfungen beim Start und endet sofort, wenn ein Funkgerät, ein Rack, eine Antwort oder ein Spieler fehlt oder auf einer Maschine ein Skriptfehler auftritt. Der Grund steht dann im Log unter "the round went through to its end".

**TeamSpeak ist ersetzt:** Das Szenario löst auf dem empfangenden Client das Ereignis aus, das sonst das ACRE2-Plugin schickt, wenn jemand die Sprechtaste drückt. Ab da läuft ACRE2 normal, und das Szenario liest in jedem Frame, welche Signalqualität ACRE2 an das Plugin geben würde.

Das zeigt der Test deshalb **nicht**:

- ob und wie gut man etwas hört (Lautstärke, Verzerrung, Lautsprecher), und was TeamSpeak und das Plugin an Verzögerung dazugeben,
- echtes Netz: Ping, Paketverlust, verschiedene Steam-Konten, BattlEye, Signaturprüfung,
- die Zeus-Oberfläche: der Turm entsteht per Skript auf einem Client,
- mehr als zwei Spieler.

## Slots

| Slot | Seite | Sprachen | Zweck |
|---|---|---|---|
| BLUFOR 1-7 | BLUFOR | en | Tester |
| BLUFOR 8 - Dolmetscher | BLUFOR | en + ru | B01, B03 (bekannte Sprache) |
| Spielleiter 1/2 - Zeus | BLUFOR | en + ru | Zeus (Game Master), R06, R08 |
| OPFOR 1-2 | OPFOR | ru | B01 (fremde Sprache); Relais helfen allen Seiten |

Alle bekommen PRC-343, PRC-152 und PRC-117F (Rucksack), Preset `mptest`: Kanal 1 "MPT RELAY" 60 MHz, Kanal 2 "MPT ZWEI" 62,5 MHz bei PRC-152 und PRC-117F. Respawn an der Basis (Hauptflugplatz), danach wieder alle Funkgeräte.

## Was die Mission aufbaut

- **Zwei Relais aus `mission.sqm`** (3DEN-Weg der Relais-Objekte, Attribut Preset = `mptest`): Medium und Large. Ihr Init-Feld setzt sie auf dem Server auf den höchsten freien Punkt im Umkreis von 1,5 km (`mptest_fnc_placeOnHill`), bevor das Addon das Terminal baut.
- **Testpunkte**: der Server sucht je Relais zwei Punkte A und B, die die Antenne sehen, sich gegenseitig aber nicht (Gelände dazwischen, `mptest_fnc_survey`). Das Ergebnis steht im RPT (R03) und als Teleport-Ziele im Spiel.
- **Lautsprecher-Station** an der Basis: Terminal mit zwei Racks, PRC-152 (hat Lautsprecher) und PRC-117F (hat keinen).
- **Zeus** für die Slots Spielleiter 1/2 (im Singleplayer für den Spieler), mit allen geladenen Addons.
- **ACE-Aktionen am Turm** (nur aus der Mission): "MP-Test: Turm zerstören" und "Turm reparieren".

## Ablauf der Checkliste

1. Alle joinen. Nach ca. 1-2 Minuten steht im Chat "MP-Test: Checks fertig". Jede Maschine hat dann ihre Start-Checks geloggt.
2. Karte öffnen > **Aufgaben**: eine Aufgabe je Test, in vier Gruppen. Darin steht, warum wir das testen, wer gebraucht wird, was zu tun ist und was passieren soll. Dieselben Texte stehen unter **MP-Test: Aufgaben**.
3. Die Reihenfolge ist egal. Die nächste offene Aufgabe wird vorgeschlagen, jede andere lässt sich anklicken. Die Links im Text teleportieren zum Ort.
4. Am Ende des Textes auf die Antwort klicken. **Notiz schreiben** öffnet die Checkliste mit diesem Test; bei "Funktioniert nicht" bitte immer eine Notiz.
5. Nach Änderungen (Relais aus, Turm zerstört, Zeus-Relais gesetzt, JIP): **MP-Test > Checks jetzt (ich + Server)** oder **Checks jetzt (alle Maschinen)**.
6. Jede Markierung steht im RPT des Spielers und zusätzlich im Server-RPT.

| Id | Test | Automatisch geprüft |
|---|---|---|
| E01 | Umgebung und Versionen | Versionen (acrex, ACRE2, CBA, ACE, ZEN), Rolle der Maschine, Preset |
| E02 | Funkgeräte und Respawn | Funkgeräte und Frequenz Kanal 1 nach Start und Respawn |
| R01 | Relais-Liste und JIP | Relais-Liste je Maschine, jedes Relais-Objekt in der Liste |
| R02 | Rack-Funkgeräte am Terminal | Rack-Funkgeräte je Relais, Kanal 1; Terminal nach Zerstörung weg |
| R03 | Funk über Relais im Gelände | Geländeprüfung der Punkte; Signal direkt / über Relais, Legs, benutztes Relais |
| R04 | Relais an/aus über das Funkgerät | Zustandswechsel auf jeder Maschine; ein ausgeschaltetes Relais wird nicht benutzt |
| R05 | Turm zerstört: Terminal weg | 5 s nach der Zerstörung: Terminal gelöscht, Relais inaktiv (jede Maschine) |
| R06 | Zeus: Relais setzen und reparieren | neue Relais und ihre Racks, Zustand nach einer Reparatur |
| R07 | 30-km-Filter | kein Leg für einen Sender über 30 km von allen Relais |
| R08 | Leistung mit mehreren Relais | ms je Aufruf der Signalfunktion, FPS |
| R09 | Dedicated: Racks warten auf den ersten Spieler | Zeit erster Spieler / Rack-Initialisierung (Server) |
| B01 | Babel: Sprach-Symbol | Sprachen, erkannte Sprecher, Lautstärke der anderen |
| B03 | Babel: Sprache im Funk (nur mit PR #15) | nichts |
| B04 | Babel: Sprechblase hinter einer Wand (nur mit PR #15) | nichts |
| L01 | Lautsprecher am PRC-152-Rack | Funkgeräte der Station, Lautsprecher-Zustand |
| L02 | PRC-117F ohne Lautsprecher | `setRadioSpeaker` gibt false zurück |

Nicht automatisch prüfbar (nur per Markierung): ob man etwas hört (Funk über Relais, Lautsprecher; das Babel-Symbol braucht echtes Sprechen über TeamSpeak), wie Symbol und HUD-Blase aussehen, Ruckler, und was nach einer Zeus-Reparatur passieren soll.

## Aufgaben

Der Server führt den Stand jeder Aufgabe, er ist für alle gleich, auch für spätere Spieler (`mptest_taskState`).

- Schritte mit `[x]` erkennt das Spiel selbst, zum Beispiel "Funkgerät am Turm aus". Was nur ein Mensch beurteilen kann, braucht immer eine Antwort.
- **Erfolgreich**: alle erkennbaren Schritte erledigt und genug Spieler sagen, dass es geht (R03 und R04: zwei, sonst einer).
- **Fehlgeschlagen**: ein Spieler sagt "Funktioniert nicht", auch wenn das Spiel alle Schritte erkannt hat. Eine neue Antwort desselben Spielers ersetzt seine alte.
- **Abgebrochen**: alle Antworten sind "Überspringen".
- Im RPT: `step ... | detected by`, `steps | the game detected all` (Spiel), `MARK` (Spieler) und `task | ... decided by`.

R07 und R09 haben keine Aufgabe, sie laufen ganz automatisch.

### In einer anderen Mod verwenden

Der Ordner `framework\` ist der allgemeine Teil: Aufgaben, Antworten, Stand, Checkliste, Log. Er braucht weder CBA noch ACRE2 noch acrex, nur Befehle und Funktionen des Spiels. Eine andere Mission übernimmt ihn unverändert und bringt mit:

1. `functions\fn_tests.sqf`: die eigene Testliste (Aufbau im Kopf der Datei),
2. `stringtable.xml`: die Schlüssel `STR_mptest_ui_...` übernehmen, die Texte der eigenen Tests schreiben,
3. `description.ext`: die Klasse `framework` in `CfgFunctions` und `mptest_logTag`,
4. `[] spawn mptest_fnc_taskServer;` in `initServer.sqf` und `[] spawn mptest_fnc_taskClient;` in `initPlayerLocal.sqf`.

Auswerten: `tools\mptest-report.ps1 -Mission <Missionsordner>` nimmt Tag, Testtitel und Skriptnamen aus dieser Mission.

### Alleine testen: test.VR

`hemtt launch test` hat dieselben Aufgaben für das, was eine Person ansehen, anklicken oder anhören muss: Sprechblasen und Funkzeile von Babel, die Einstellungen, das Relais in Zeus und am Terminal. "Aufbauen und dorthin teleportieren" in einer Aufgabe stellt ihre Szene auf einer freien Fläche auf, bringt dich hin und setzt die Aufgabe zurück, so lässt sie sich ohne Neustart wiederholen. Die Einheiten der Mission bleiben unberührt.

```powershell
.\tools\mptest-report.ps1 -Mission test.VR
```

## Log-Format

```
[ACREX_MPTEST] 2026-12-12T14:03:22.123Z | S20261212T140100 | client:Player1#AbC123 | R03 | PASS | relay used Medium | relay '0' (pair relay 0)
```

UTC-Zeit, Session (vom Server, gleich für alle Maschinen einer Runde), Maschine (`server`, `host:<Name>#<Hash>`, `client:<Name>#<Hash>`; Hash = Anfang des Hashs der Steam-UID), Test-Id, Status (`PASS`, `FAIL`, `INFO`, `MARK`), Details. Automatische Checks: `<Check> | <Wert>`. Markierungen: `MARK | PASS | #<Nummer> | <Notiz>`.

## RPTs einsammeln

- **Clients und Listen-Server-Host**: `%LOCALAPPDATA%\Arma 3\Arma3_x64_<Datum>_<Zeit>.rpt` (das neueste nach dem Spiel).
- **Dedicated Server**: im Profil-Ordner des Servers (Parameter `-profiles=`, sonst neben der `arma3server_x64.exe`), `arma3server_x64_<Datum>_<Zeit>.rpt`.

Alle RPTs in einen Ordner legen (Namen egal).

## Auswerten

```powershell
.\tools\mptest-report.ps1                                    # neuestes RPT in %LOCALAPPDATA%\Arma 3
.\tools\mptest-report.ps1 C:\mptest\runde1                   # alle *.rpt im Ordner
.\tools\mptest-report.ps1 server.rpt, a.rpt, b.rpt           # einzelne Dateien
.\tools\mptest-report.ps1 C:\mptest\runde1 -Timeline         # zusätzlich alle Zeilen nach Zeit
.\tools\mptest-report.ps1 C:\mptest\runde1 -Session S20261212T140100
```

Das Skript nimmt die neueste Session (oder `-Session`, `-AllSessions`), führt die Zeilen nach UTC-Zeit zusammen, entfernt die Server-Kopien der Markierungen und zeigt je Test:

- automatisch: das letzte Ergebnis jedes Checks je Maschine (FAIL-Zeilen, die später PASS wurden, nur als Hinweis),
- die letzte Markierung jedes Spielers mit Notiz,
- Konflikte: Spieler uneinig, Markierung gegen das automatische Ergebnis, unterschiedliche Mod-Versionen,
- Skriptfehler aus Mission oder Mod in den RPTs.

Ergebnis je Test: `PASS`, `PASS (auto)` (nur automatisch), `FAIL`, `SKIP`, `INFO only`, `OPEN` (nichts). Das Skript schreibt `mptest-report-<Session>.md` neben das erste RPT und endet mit Exit-Code 0 (kein FAIL, kein Konflikt, keine Skriptfehler) oder 1.

## Smoke-Test ohne Mitspieler

Mit einer Datei `smoke.txt` im Missionsordner (gitignored) startet `init3DEN.sqf` die Vorschau selbst, und das Spiel beendet sich nach den Start-Checks:

```powershell
New-Item .hemtt\missions\mptest.Altis\smoke.txt
hemtt launch default mptest
Remove-Item .hemtt\missions\mptest.Altis\smoke.txt
.\tools\mptest-report.ps1
```
