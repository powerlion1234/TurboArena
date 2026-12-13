# Turbo Arena – Anleitung

Ein eigenes 3D-Arena-Spiel (Godot 4.3) für Android, Querformat, mit Menü.
Alle Figuren, Namen, Sounds und das Icon sind eigene Erfindungen und werden beim Start aus Code erzeugt.

## Inhalt

- Hauptmenü mit fünf Seiten: **Spielen** (Modus, Bot-Schwierigkeit), **Brawler** (Auswahl, Werte, Reichweite, Freischalten), **Shop** (Brawler kaufen, Tagesgeschenk), **Quests** (Tages-Quests, Level), **Sammlung** (Pokale je Brawler, Statistik)
- Sechzehn Brawler: Bolt, Rocko, Mira, Dorn (von Anfang an) sowie Flare, Brutus, Vex, Moss, Riko, Nyx, Pip, Tika, Bruno, Gus, Lumi, Kaz (mit Münzen und Mindestlevel freischalten). Zwei neue Super-Arten: Sog-Strudel (Pip) und Schutzkuppel (Bruno).
- Fünf Arena-Welten mit eigenem Layout, eigener Optik und Kulisse: Staubschlucht, Moosruinen, Frostwerk, Neonhafen, Bonbonfabrik. Auswahl auf der Seite Spielen (Pfeile neben dem Vorschaubild, oder Zufall).
- Kampfkamera: schräge Draufsicht, folgt weich, schaut leicht in Laufrichtung voraus.
- Entwickler-Code: Einstellungen, Feld "Code eingeben", Code `TURBOALL` schaltet alle Brawler lokal und dauerhaft frei (Münzen, XP und Pokale bleiben unverändert).
- Vier Modi: Solo-Showdown, Duo-Showdown (2er-Teams), Juwelenjagd (3 gegen 3), Tresorraub (3 gegen 3). Kein Friendly Fire.
- Passive Heilung: nach 3 Sekunden ohne Schaden heilst du dich selbst, Schaden unterbricht es sofort. Gilt für alle gleich, auch für Bots.
- Bots in drei Schwierigkeiten (Leicht, Normal, Schwer). Sie reagieren verzögert, zielen ungenau, treffen nicht immer und setzen den Super nur ein, wenn er etwas treffen würde.
- Fortschritt: XP, Level, Münzen, Pokale pro Brawler, Tages-Quests. Alles wird gespeichert, alte Spielstände laden weiter.

## Steuerung

Handy (Querformat, mehrere Finger gleichzeitig):
- Linke Seite: Joystick zum Laufen
- Roter Knopf: Angriff. Antippen = Auto-Zielen. Halten und ziehen = selbst zielen, dabei erscheint die Reichweiten-Vorschau (Bahn, Fächer oder mehrere Bahnen). Loslassen schießt.
- Gelber Knopf: Super, sobald er geladen ist. Halten und ziehen = zielen, dabei erscheint die Vorschau des Supers (Kreis mit Radius, Strahl, Fächer, Sprungstrecke oder Zielkreis). Loslassen löst aus. Zum Abbrechen den Finger auf das rote X ziehen und loslassen. Antippen löst mit Auto-Ziel aus.
- Oben links II: Pause mit Weiter, Einstellungen, Match verlassen

PC (zum Testen):
- WASD / Pfeiltasten laufen
- Linke Maustaste halten = Angriff zielen, loslassen = schießen
- Rechte Maustaste oder Leertaste / E halten = Super zielen, loslassen = auslösen, Esc = abbrechen (Esc sonst Pause)

## Die Modi

- **Solo-Showdown**: sechs Kämpfer, Gas wird enger, Power-Würfel aus Kisten. Letzter gewinnt.
- **Duo-Showdown**: drei Teams zu zwei. Letztes Team am Leben gewinnt.
- **Juwelenjagd**: Juwelen kommen aus der Mitte. Hat dein Team 10, läuft ein 15-Sekunden-Countdown. Fällt ein Träger, lässt er seine Juwelen fallen. Respawn nach 4 Sekunden, Zeitlimit 3 Minuten.
- **Tresorraub**: zerstöre den gegnerischen Tresor, schütze deinen. Respawn nach 5 Sekunden, nach 3 Minuten gewinnt der Tresor mit mehr Leben.

## APK über GitHub bauen (vom Handy aus mit Termux)

1. In Termux einmalig: `pkg install git gh unzip` und `gh auth login`
2. Neues leeres Repo auf GitHub anlegen, z. B. `turbo-arena`
3. ZIP entpacken und hochladen:
   ```
   unzip TurboArena.zip
   cd turbo-arena
   git init -b main
   git add -A
   git commit -m "Turbo Arena"
   git remote add origin https://github.com/DEIN-NAME/turbo-arena.git
   git push -u origin main
   ```
4. Auf GitHub unter **Actions** startet „Android APK bauen“ automatisch (dauert ca. 5 bis 10 Minuten).
5. Fertige APK: im Repo rechts unter **Releases** (direkter Download am Handy) oder im Lauf unter **Artifacts**.
6. APK öffnen und installieren (Android fragt einmal nach „Unbekannte Quellen“ erlauben).

Die APK ist mit dem Debug-Schlüssel signiert. Das reicht zum Installieren und Spielen, nicht für den Play Store.

## Anpassen

- Brawler-Werte (Leben, Schaden, Tempo, Reichweite, Super), Modi, Schwierigkeiten, XP/Level: `scripts/game.gd`
- Neue Figur: Eintrag in `Game.BRAWLERS` plus eine `_build_...`-Funktion in `scripts/brawler_model.gd`
- Bot-Verhalten: `scripts/bot_brain.gd`, Schwierigkeitswerte in `Game.DIFFS`
- Maps: Farben, Texte und Layouts in `scripts/maps.gd` (Layout einer Hälfte schreiben, wird gespiegelt; `MapDefs.validate` prüft Abstände), Optik und Kulissen in `scripts/map_art.gd`, Bodenmuster in `shaders/ground.gdshader`
- Kamera (Höhe, Neigung, Vorausblick): Konstanten `CAM_...` in `scripts/arena.gd`
- Gas-Tempo und Schaden: `_update_gas` in `scripts/arena.gd`
- Sounds und Icon neu erzeugen: `python3 tools/gen_assets.py`

## Testen ohne Handy

`tools/autotest.tscn` ist ein Selbsttest (Umgebungsvariable `TEST`: `ui`, `save`, `geo`, `maps`, `regen`, `bots`, `touch`, `modes`, `balance`), z. B.
`TEST=geo godot --headless --path . --fixed-fps 60 res://tools/autotest.tscn`.
`tools/shot.tscn` macht Screenshots (siehe Kommentar in `tools/shot.gd`).


## Stufe 1 des Redesigns (Trios, Menü, neue Fähigkeiten)

- 18 Brawler in 6 Trios (je 3 Mitglieder, 3 verschiedene Rollen, eigener Name, Emblem, Farbe, Hintergrundgeschichte). Neu: Marlo (Enterhaken, Nebelhorn) und Sumi (Dreierschuss, Schattensprung).
- Jeder Super hat jetzt einen eigenen Typ: ring, rocko slam, beam, boost, cone, ram (Brutus Rammbock), cloak (Vex Tarnmantel), heal, dash (Riko), bomb (Nyx), pull (Pip), leap (Tika Beutesprung), shield, salvo (Gus Breitseite), swarm (Lumi), focus (Kaz), fog (Marlo), tele (Sumi).
- Tika kämpft jetzt im Nahkampf (Hieb trifft sofort, nicht durch Wände, Schlagbild statt Geschoss).
- Menü: Seiten Spielen, Brawler (Filter nach Trio, Rolle, Rarität, Status; Detailseite mit drehbarem Modell, Favoritenstern), Trios, Shop, Quests, Profil. Favoriten und Meisterschaft werden gespeichert.
- Tests: `TEST=geo`, `aim`, `duo`, `ui` prüfen Vorschau = Wirkung für alle neuen Fähigkeiten, Trios, Filter und Speicherung.
