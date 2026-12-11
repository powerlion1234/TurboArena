# Turbo Arena – Anleitung

Ein eigenes 3D-Arena-Spiel (Godot 4.3) für Android, Querformat, mit Menü.
Alle Figuren, Namen, Sounds und das Icon sind eigene Erfindungen und werden beim Start aus Code erzeugt.

## Inhalt

- Lobby mit 3D-Bühne, vier Brawlern (Bolt, Rocko, Mira, Dorn), Werte-Anzeige, Einstellungen
- Showdown: du gegen 5 Bots, Kisten mit Power-Würfeln, Büsche zum Verstecken, schrumpfendes Gas
- Steuerung: Joystick links, roter Angriffsknopf (tippen = Auto-Zielen, ziehen = selbst zielen), gelber Super-Knopf
- Pokale werden gespeichert, Ergebnis-Bildschirm mit Konfetti bei Sieg
- Am PC zum Testen: WASD, Linksklick = schießen, Leertaste = Super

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

- Brawler-Werte (Leben, Schaden, Tempo, Reichweite, Super): `scripts/game.gd`
- Neue Figur: Eintrag in `Game.BRAWLERS` plus eine `_build_...`-Funktion in `scripts/brawler_model.gd`
- Karte (Anzahl Wände, Kisten, Büsche, Größe): `scripts/arena.gd`
- Gas-Tempo und Schaden: `_update_gas` in `scripts/arena.gd`
- Sounds und Icon neu erzeugen: `python3 tools/gen_assets.py`

## Testen ohne Handy

`tools/autotest.tscn` spielt ein komplettes Match automatisch durch, `tools/shot.tscn` macht Screenshots.
