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

`tools/autotest.tscn` ist ein Selbsttest (Umgebungsvariable `TEST`: `ui`, `save`, `geo`, `aim`, `duo`, `kits`, `skins`, `maps`, `regen`, `bots`, `touch`, `modes`, `balance`), z. B.
`TEST=geo godot --headless --path . --fixed-fps 60 res://tools/autotest.tscn`.
`tools/shot.tscn` macht Screenshots (siehe Kommentar in `tools/shot.gd`).


## Stufe 1 des Redesigns (Trios, Menü, neue Fähigkeiten)

- 18 Brawler in 6 Trios (je 3 Mitglieder, 3 verschiedene Rollen, eigener Name, Emblem, Farbe, Hintergrundgeschichte). Neu: Marlo (Enterhaken, Nebelhorn) und Sumi (Dreierschuss, Schattensprung).
- Jeder Super hat jetzt einen eigenen Typ: ring, rocko slam, beam, boost, cone, ram (Brutus Rammbock), cloak (Vex Tarnmantel), heal, dash (Riko), bomb (Nyx), pull (Pip), leap (Tika Beutesprung), shield, salvo (Gus Breitseite), swarm (Lumi), focus (Kaz), fog (Marlo), tele (Sumi).
- Tika kämpft jetzt im Nahkampf (Hieb trifft sofort, nicht durch Wände, Schlagbild statt Geschoss).
- Menü: Seiten Spielen, Brawler (Filter nach Trio, Rolle, Rarität, Status; Detailseite mit drehbarem Modell, Favoritenstern), Trios, Shop, Quests, Profil. Favoriten und Meisterschaft werden gespeichert.
- Tests: `TEST=geo`, `aim`, `duo`, `ui` prüfen Vorschau = Wirkung für alle neuen Fähigkeiten, Trios, Filter und Speicherung.

## Stufe 2 (12 neue Brawler, Skins)

- 30 Brawler in 10 Trios. Neue Trios: Schrottplatz-Crew (Rivet, Pogo, Torque), Nebelzirkus (Morrow, Klink, Velvet), Wolkenbahn (Skiff, Mica, Rumble), Tiefsee-Expedition (Nori, Brine, Astra). Jeder hat einen eigenen Super (30 verschiedene Typen) und eigene Geschossform.
- Neue Angriffsarten: Nahkampf-Kombo (Klink), Wurf mit Fallen/Minen/Ladungen (Rivet, Pogo, Brine), Bumerang (Morrow), Abpraller (Rumble), Aufladen (Mica), Spurzone (Velvet), Heilen/Markieren von Verbündeten (Torque, Astra). Gegnerische Geschosse haben eine Stachelkrone, freundliche einen glatten Ring.
- Skins (nur Optik, ändern nie Werte, Trefferfläche oder Sichtbarkeit), 4 pro Brawler: Basis, Ungewöhnlich (Farbvariante, 3 Matches), Episch (Serien-Set mit Kopfbedeckung/Ausrüstung, 1600 Münzen), Legendär (Gold mit Krone, Umhang, Aura, goldenem Geschoss, 3500 Münzen und 10 Matches). Kein Echtgeld, keine doppelten Freischaltungen. Im Brawler-Menü über den Knopf "Skins". TURBOALL schaltet alle frei.
- Code: `scripts/skins.gd`, `scripts/deploy.gd`, Tests `TEST=skins`, `TEST=kits`.
- Ausprobieren: Knopf auf der Brawler-Seite startet das Trainingsgelände (Übungspuppen heilen sich, unendlich Munition und Super, kein Gas; Pause beendet). Funktioniert auch für noch gesperrte Brawler.
- Statussymbole über den Kämpfern (verlangsamt, markiert, unsichtbar, festgesetzt, verbunden, verstärkt) und Statistik nach dem Match (Schaden, Eingesteckt, Supers).
- Test: `TEST=training`.
- Match-Intro (Trio, Rolle, Gegner), Tipps im Spiel (einmalig, in den Einstellungen unter "Zugang" zurücksetzbar), Einstellungen mit Reitern Steuerung (Auto-Zielen, Linkshänder, Tastengröße), Audio (Regler), Grafik (niedrig, Wackeln), Zugang (Farbenblind Blau/Gelb, weniger Blitze, große Schrift).
- Skin-Quest: täglich eine vierte Quest ("Spiele 3 Matches mit X") schaltet den Episch-Skin frei.
- Einschlag-Effekte je Geschossart (schwer, Schnitt, Spritzer, Wolke, Funken), Schwachwände (Orange gestreift): nur Rivets Ladung zerstört sie. Bots greifen gegnerische Köder an.
- Wochen-Event (Quests-Seite): 6 Matches in einem wechselnden Modus schalten einen Legendär-Skin frei. Bot-Teamspiel: Fokusfeuer auf Schwache, Nähe zum Verbündeten.

- Animationen: Atmen und Umschauen im Stand, Laufzyklus, Nahkampf-Schwung, Super-Pose (Arme hoch), Trefferreaktion, Betäubt-Wackeln, Tod (nach hinten kippen), Spawn-Pop, Sieg-/Niederlagenpose.

## Stufe 3 (Wände überwinden, eigene Angriffe)

- Supers über Wände: Tika (Beutesprung, landet mit Einschlag), Riko (Hechtsprung, schadet allem unter der Flugbahn), Pogo (Sprungpad), Sumi (Teleport durch Wände), Vex (Dolchsprung: teleportiert sich hinter den nächsten sichtbaren Gegner, sticht zu und tarnt sich danach).
- Angriffs-Eigenheiten: Rocko Streuschuss (nah stärker), Mira Fernschuss (fern stärker), Brutus Betäubung, Bruno/Nyx Rückstoß, Dorn Dreierfeuerstoß, Flare Brandzone, Vex Hinterhalt (x1.5 aus Tarnung/Busch), Moss Verlangsamung, Pip Gift (Schaden über Zeit), Lumi Zielsuche, Kaz Markierung, Sumi Aufdecken, Morrow Kettenschaden, Gus Kanonenkugel (Flächenschaden über Wände), Riko durchschlagend. Nur Bolt hat einen reinen Standardschuss.
- Die Brawler-Seite beschreibt Angriffsart und Extras. Neues Statussymbol: Gift/Brand (grüne Bombe).
- Tests: `TEST=kits` (inkl. Angriffs-Eigenheiten), `TEST=geo` (Wandüberquerung).
- Redesign (erste Runde): Menü-Hintergrund, Scheiben und Podest in der Farbe des Trios; Brawler-Karten mit Seltenheits-Rahmen und Trio-getöntem Hintergrund, ausgewählte Karte weiß umrandet; weichere Schatten an Panels und Knöpfen; alle Figuren mit Trio-Bodenring und Trio-Schulterpolstern (Skins färben sie nicht um).
- Noch nicht umgesetzt: eigenes Detail-Modell pro Brawler (Kleidung, Gesichter), neue Schrift, Test auf echtem Gerät; Sprungbogen und Effekte nicht visuell geprüft.
- Werfer (Rivet, Pogo, Brine, Gus): Wurfweite frei wählbar, Daumen weiter ziehen = weiter werfen, Maus = bis zum Zeiger; Antippen = Auto-Ziel oder volle Reichweite.

## Stufe 4 (Neue Trios, eigene Geschosse)

- 3 neue Trios mit je 3 Brawlern (jetzt 39), neues Schwebe-Design (leuchtende Kerne, freie Hände):
  - Chronos-Orden: Tempus (Zeitblase bremst Gegner und Schüsse), Echo (Schuss kommt als Echo nochmal, Super: Nachbild schießt mit), Kronos (Zeiger zieht heran, Super: Zeitstopp mit gespeichertem Schaden).
  - Kristallkrone: Frost (3 Frost-Treffer = eingefroren, Super: Frostnova), Prisma (Strahl durchdringt, prallt ab, heilt; Super: Portal-Paar), Geode (Panzer wächst, Super: Bersten gibt eingesteckten Schaden zurück).
  - Nachtmarkt: Vesper (Lebensraub, Super: Blutmond), Joker (Zufallsschaden 40-200%, Super: Würfelwurf 1-6), Mull (Haftladung, Super: Untergrund unverwundbar durch Wände).
- Neue Geschossformen: Tika Kralle, Bruno Faust, Rumble Trommel, Dorn Dorn, Lumi Leuchtkäfer, Pogo Feder, Brine Seeigel, Rivet Mutter, Riko Wurfklinge plus eigene Formen für die 9 Neuen.
- Neu ersetzte Supers: Dorn Dornenkranz (Schadens-Aura), Bolt Überladung (Blitze springen über).
- Tests: `TEST=kits` enthält die Prüfungen der neuen Mechaniken.

## Stufe 5 (Brawl-Stars-Proportionen, Gadgets, Starpowers, Trio Sternenjäger)

- Alle Modelle bekommen größere Köpfe, dickere Arme und größere Füße.
- Gadgets (Knopf links über dem Super, Taste Q; seit Stufe 7 unbegrenzt mit 16 s Abklingzeit) und Starpowers (dauerhaft): Auswahl auf der Brawler-Seite. Seit Stufe 7 hat jeder Brawler je 2 Gadgets und 2 Starpowers. Bots benutzen Gadgets automatisch, Starpower 1.
- Sternenjäger: Nova (Plasmakugel mit Splittern, Jetpack), Orbit (Ionenpuls heilt Verbündete, Satellitenschild), Kosmo (riesige Asteroiden, Schwerkraft-Umkehr).

## Stufe 6: Nagerbande (Mike, Nuss, Bibo)

- **Mike** (Schadensverursacher): weiße Maus. Käsekugeln hinterlassen eine klebrige Spur (verlangsamt). Super "Haifisch-Tunnel": Er taucht unter, nur die Nase ragt heraus, unverwundbar, durch Wände, Treffer verlängern die Zeit und heilen ihn. Super nochmal drücken = auftauchen (immer an einer freien Stelle, nie in der Wand). Gadgets: Käsefalle, Schwanzpeitsche. Starpowers: Stinkkäse, Hungriger Hai.
- **Nuss** (Artillerie): abprallende Eicheln, Super "Nussregen" (7 Eicheln in einen Zielkreis). Gadgets: Flinker Satz, Eichelhaufen. Starpowers: Querschläger, Dichter Pelz.
- **Bibo** (Tank): rollende Baumstämme mit Rückstoß, Super "Staudamm" (Wallring aus 8 Holzwänden plus Heilung). Gadgets: Biberpelz, Schwanzklatscher. Starpowers: Meisterbau, Dicke Rinde.


## Stufe 7: Gadgets und Starpowers für alle 45 Brawler

- Alle 39 Brawler ohne Gadgets haben jetzt je **2 Gadgets und 2 Starpowers** (Brawler-Seite: Knöpfe "Gadget" und "Starpower" zum Wechseln).
- **Gadgets sind unbegrenzt nutzbar, Abklingzeit 16 s** (`Game.GAD_COOLDOWN`). Der Knopf zeigt die Restzeit als Ring und Zahl. Er sitzt jetzt links oberhalb des Super-Knopfs, weit weg vom Angriffsknopf (Linkshänder gespiegelt).
- Gadget-Arten: Raketenstoß/Rückwärtssprung, Vorwärtssturm (Schaden), Geschossring, Heilung über Zeit, Heilpuls für das Team, Betäubungsring, Wegstoß, Schlag mit Rückstoß, Verlangsamungs-Pfütze, Fallen, Markierung (+25% Schaden), Tempo, Sofort-Nachladen, Super aufladen, Tarnung, Schadensschutz.
- Starpowers (Wert steht in der Beschreibung): weniger Schaden, mehr Schaden, Tempo, schneller nachladen, Lebensraub, Super lädt schneller, Gadget lädt schneller, mehr Schaden unter 50% Leben, Heilung bei Abschuss, stärkere Gadgets.
- Daten stehen in `scripts/game.gd` (pro Brawler `gadgets` und `stars`, Starpower mit `eff` und `v`), Wirkung in `Fighter.use_gadget` und `Fighter.star_val`.
- Test: `TEST=kits` prüft alle 45 Brawler (Daten, Gadget benutzbar, Abklingzeit, mehrfach nutzbar).
- **Nicht getestet:** In dieser Umgebung gab es kein Godot. Der Code ist sorgfältig gegengelesen, aber noch nicht gestartet. Bitte nach dem Build `TEST=kits` bzw. das Spiel kurz probieren.

## Stufe 8: Brawler-Creator

- Neue Menüseite **Creator** (zwischen Brawler und Trios). Links alle Optionen, rechts Zusammenfassung, Stärke-Balken und Speichern. In der Mitte siehst du dein Modell live (ziehen = drehen).
- **Werte:** Leben, Tempo, Schaden, Geschosse pro Schuss, Streuwinkel, Reichweite, Nachladezeit, Geschosstempo, Geschossgröße, Abpraller, Salve, Durchschlagend.
- **Angriff:** 24 Geschossformen und 15 Effekte (Rückstoß, Verlangsamen, Betäuben, Gift, Markieren, Zielsuchend, Splitter, Lebensraub, Frost, Heranziehen, Kettenblitz, Aufdecken, Nah/Fern stärker).
- **Super:** Du wählst den Super eines beliebigen Standard-Brawlers und stellst die Stärke ein (0,7x bis 1,3x).
- **Gadgets und Starpowers:** je 2 frei aus allen Gadgets bzw. allen werte-basierten Starpowers der Standard-Brawler (« » springt 10 weiter).
- **Aussehen:** 6 Körper, 5 Köpfe, 6 Augen, 4 Münder, 11 Kopfschmuck-Teile, 6 Rücken, 4 Schulter-Varianten, 3 Arme, 3 Hände, 3 Füße, 5 Muster, Leuchtring, drei Größenregler und 4 Farben aus 20 Tönen (Haupt, Zweit, Kopf, Geschoss).
- **Stärke-Grenze:** Die Bewertung (Leben, Schaden pro Sekunde, Reichweite, Tempo, Effekt, Super) darf 115 % nicht überschreiten. Darüber lässt sich nicht speichern. Das hält die eigenen Brawler fair gegenüber den normalen.
- **Speichern:** bis zu 12 eigene Brawler, Datei `custom_brawlers.json` im Spielordner. Sie sind sofort freigeschaltet, erscheinen auf der Brawler-Seite (Seltenheit "Eigener", Filter vorhanden), haben Pokale und Meisterschaft, und Bots können sie ebenfalls benutzen. Löschen mit doppeltem Tippen ("Sicher?").
- **Ausprobieren:** "Speichern und ausprobieren" startet das Trainingsgelände mit deinem Brawler.
- Eigene Brawler haben kein Trio und keine Wochen-Quests. Skins gehen technisch, sind aber nicht auf sie abgestimmt.
- Code: `scripts/creator.gd` (Daten, Bewertung, Speichern), `scripts/creator_page.gd` (Menüseite), `BrawlerModel._build_custom` (Modell). Test: `TEST=creator`.
- Die Profilseite zeigt jetzt "Version: Stufe 8, Build N" (N = GitHub-Lauf-Nummer), damit du erkennst, welche APK läuft.
- **Nicht getestet:** Auch dieser Stand lief noch nicht in Godot. Bitte nach dem Build `TEST=creator` oder den Creator am Handy prüfen.

## Stufe 9: Drei neue Modi
- **Brawlball** (3 gegen 3): Ball ins gegnerische Tor schießen (Schüsse und Rempeln bewegen ihn). Wer zuerst 2 Tore hat, gewinnt, sonst zählt der Stand nach 3 Minuten. Nach jedem Tor Anstoß.
- **Kopfgeld** (3 gegen 3): Jeder Abschuss gibt 1 Stern plus das Kopfgeld des Opfers (wächst mit jedem Abschuss, max. 5). Wer zuerst 12 Sterne hat oder nach 3 Minuten vorne liegt, gewinnt.
- **Zonenkontrolle** (3 gegen 3): Zone in der Mitte; nur wenn ein Team allein drin steht, sammelt es Punkte. 100 Punkte oder bester Stand nach 3 Minuten gewinnt.
- Bots spielen alle drei Modi. Neuer Test: `TEST=newmodes`; die Modi sind auch in den Karten-/Modus-Tests enthalten.
- **Nicht getestet**: Es gab keine Godot-Umgebung. Bitte zuerst Brawlball prüfen (Tore, Ball-Physik, Anstoß).

## Stufe 10: Knockout, neue Gadgets, besserer Creator
- **Knockout** (3 gegen 3): Runden ohne Respawn, wer zuerst 2 Runden gewinnt. Nach 75 s entscheidet das Leben der Überlebenden. Test: `TEST=newmodes`.
- **5 neue Gadget-Typen** für 10 Brawler (zweites Gadget getauscht): Blitzgewitter/Funkenregen (zufällige Salve), Felsenschutz/Eisenwall (heilen + Schild), Sternenfrost/Frostschatten (Schaden + Verlangsamung), Blutdurst/Wurzelsog (Schaden + Lebensraub), Überdrehen/Nachtrausch (Tempo + volle Munition).
- **Creator**: Beschreibung unter Effekt, Super, Gadgets und Starpowers; Buttons Links/Rechts drehen und Zufall; neue Optionen: Körper Fass, Augen Müde/Böse, Mund Grinsen/Fangzähne, 4 neue Kopfschmuck-Teile, Panzer auf dem Rücken, Muster Herz/Blitz, neue Zeilen Augenbrauen, Gesicht, Gürtel. Test: `TEST=creator`.
- **Nicht getestet** (keine Godot-Umgebung). Neue Modelle bitte im Creator durchklicken.
- **Creator-Vorschau**: Buttons "Angriff zeigen" und "Super zeigen" spielen in der Vorschau eine schematische Animation ab (Geschossform, Anzahl, Streuung, Reichweite; beim Super Strahl/Fächer oder Ring je nach Art). Es ist keine echte Kampfwirkung.
- **Modelle**: Alle 45 Standard-Brawler hatten schon eigene Modelle. Die 8 schlichtesten (Geode, Tempus, Kronos, Echo, Mica, Nova, Prisma, Rumble) bekamen zusätzliche Details. Ungeprüft, bitte ansehen.

## Stufe 11: Neues Menü-Layout (nach den Konzeptbildern, nicht 1:1)
- **Hauptmenü**: Seitenspalten (links Shop, Brawler, Creator, Trios; rechts Quests, Profil, Einstellungen), Namensschild mit Pokalen über dem Brawler, unten Modus-Leiste und SPIELEN. Tippen auf die Modus-Leiste öffnet die Modus- und Arena-Auswahl (mit "Fertig"). Die untere Reiter-Leiste ist weg; auf den anderen Seiten gibt es oben links "Zurück". Hinter der Bühne stehen jetzt Tribünen mit Lichtleisten und Bannern.
- **Brawler**: erst ein Raster mit Karten (5 Spalten, Filter oben). Antippen öffnet die Detailseite: links Name, Rolle, Seltenheit, Trio, Beschreibung und Knöpfe (Auswählen, Ausprob., Favorit, Skins); rechts Gadget- und Starpower-Symbole zum Auswählen mit Beschreibung, darunter die Werte. "Zurück" geht von der Detailseite zum Raster, vom Raster ins Hauptmenü.
- Kein Feuerwerk und kein Konfetti (wie gewünscht).
- **Nicht getestet** (keine Godot-Umgebung). Bitte Hauptmenü und Brawler-Seite ansehen; Abstände und Größen sind geschätzt.

## Stufe 12: Modell-Redesign (nach TURBO_ARENA_Brawler_Model_Redesign.md), Phase 1 und Teil von 3
- **Mike** komplett neu modelliert: runder Kopf mit Wangen und Schnauze, große Augen mit Pupillen und Lichtreflex, Brauen, rosa Nase mit Glanzpunkt, Mund mit zwei Schneidezähnen, Schnurrhaar-Polster, große runde Ohren mit rosa Innenform, blaue Jacke mit weißer Brust, Kragen, goldenem Saum und Schulterpolstern, Ärmel mit goldenen Manschetten, weiße Pfoten mit rosa Zehen, Hose, Beine und Sneaker mit goldenem Streifen, langer Schwanz (10 Segmente).
- **Animation (alle Brawler)**: Bewegungsstil je Rolle (Tanks stapfen breit und ruhig, Assassinen federn und lehnen sich vor, Scharfschützen ruhig usw.); Begrüßung beim Auswählen und beim Spielstart (Arm winkt kurz).
- **Mike zusätzlich**: Idle-Pose mit Daumen hoch und Hand an der Hüfte, Schwanz wedelt, Ohren zucken.
- Menü unverändert gegenüber Stufe 11. Idle, Laufen, Angriff, Super, Treffer und Besiegt gab es für alle Brawler schon.
- **Offen** (Phase 2): die restlichen 44 Brawler einzeln auf Mikes Qualitätsstufe bringen. **Nicht getestet** (keine Godot-Umgebung); bitte Mike in der Vorschau und im Match ansehen.

## Stufe 12b: Menue zurueck, Mike-Pose repariert
- Das Menue ist wieder das alte Layout: untere Navigationsleiste, Modus/Arena links, Infos rechts, SPIELEN unten, Einstellungen oben rechts, Brawler-Seite mit Liste, Modell und Details in einer Ansicht. Die Tribuenen der Stufe 11 sind entfernt.
- Mikes Stehpose: rechter Arm mit Daumen nach vorn, linke Hand nach aussen (die Winkel waren vorher falsch).
- Nicht getestet (kein Godot hier), nur Klammern geprueft.

## Stufe 13: eigene Icons fuer Gadgets und Starpowers
- Neue Datei scripts/item_icon.gd und Glyph.paint_item(): Gadgets bekommen einen runden Rahmen, Starpowers einen Rautenrahmen. Das Motiv richtet sich nach der Wirkung (Schild, Flamme, Bombe, Falle, Herz ...), die Rahmenfarbe nach dem Namen, 1-4 Punkte kennzeichnen jeden Eintrag zusaetzlich.
- Angezeigt auf der Brawler-Seite (Gadget- und Starpower-Auswahl) und im Kampf-HUD am Gadget-Knopf (zeigt das gewaehlte Gadget).
- Nicht getestet (kein Godot hier), nur Klammern geprueft.

## Stufe 14: Gruppe 1 der Figuren, Projektile mit Muendungsblitz
- Neue Modelle mit Gesicht (Augenbrauen, Mund, Glanzpunkte), Kleidung und Zubehoer: Bolt, Rocko, Mira, Dorn, Flare. Hilfsfunktionen _brow() und _smile() in brawler_model.gd.
- Alle Projektile: 22% groesser, heller Leuchtkern; beim Abschuss ein Muendungsblitz (arena._muzzle_flash).
- Nicht getestet (kein Godot hier), nur Klammern geprueft. Noch offen: eigene Angriffs-/Super-Abläufe, weitere Figuren, neues Menue, Balance.

## Stufe 14b: Projektile einzigartig, Angriffe unterschiedlicher
- Leuchtkern der Projektile entfernt (Mündungsblitz und 22% Größe bleiben).
- Mira und Geode hatten dieselbe Form (shard). Mira schießt jetzt einen Stern (star).
- Neue Flugarten in projectile.gd (fx): wobble [Ausschlag, Frequenz] = Schlangenlinie, accel = wird schneller, aoe {r, mult} = Flächenschaden beim Aufprall, dot = Blutung.
- Vergeben an: Flare (Rakete beschleunigt, Flächenschaden), Vex (Sichel in Kurven), Moss (Blase schwankt), Pip (Spirale), Astra (Komet beschleunigt, Fläche), Vesper (flatternd), Rocko (Fläche), Dorn (Blutung), Mull (Bohrer beschleunigt), Orbit (Puls schlängelt), Nuss (Eichel teilt sich), Joker (Würfel prallt einmal ab).
- Nicht getestet (kein Godot hier), nur Klammern geprüft.

## Stufe 14c: vier verschiedene Nahkampf-Angriffe
Tika, Geode, Nori und Klink nutzten denselben Treffer (Kegel vor dem Brawler). Jetzt hat jeder einen eigenen (Schlüssel "melee_style" in game.gd, Logik in fighter._melee, Schlagbild in arena.melee_fx):
- Tika "rake": drei Krallenspuren, Gegner bluten 2 s (150 Schaden/s).
- Geode "quake": Bodenwelle rundherum, schleudert alle Gegner in Reichweite weg.
- Nori "snap": Schere schnappt zu, zieht den Gegner heran und betäubt 0,4 s.
- Klink "thrust": dünner Stich nach vorn (Combo mit breitem Finisher bleibt).
Nicht getestet (kein Godot hier), nur Klammern geprüft.

## Stufe 15: Halten-zum-Laden mit Anzeige, Rueckstoss, Salven
- Halten-zum-Laden (Schluessel "charge" = Schadensbonus, "charge_t" = Sekunden bis voll): Mica (wie bisher), neu Mira (1,1 s, +100%), Kaz (0,9 s, +80%), Kosmo (1,4 s, +120%). Anzeige: goldener Bogen um die Angriffstaste (gruen und "VOLL!" bei voller Ladung) und ein Ring unter der Figur, der waechst. Bots laden mit 85%.
- Rueckstoss ("recoil"): Bolt 3,5, Flare 4,5, Nova 3,0. Der Schuetze wird beim Schuss nach hinten gestossen.
- Salven ("volley"): Sumi 3 Kunai (je 280), Morrow 2 Karten (je 430), Vesper 2 Fledermaeuse (je 300), Dorn 3 Dornen wie bisher.
- Nicht getestet (kein Godot hier), nur Klammern geprueft.

## Stufe 15b: weitere Angriffsarten
- Riko: Klinge prallt 2x an Wänden ab. Prisma: Prisma prallt jetzt 2x ab (vorher 1x).
- Nyx: Welle schlängelt sich breit und wächst. Torque: Schraubenschlüssel wird im Flug größer.
- Kronos: Zeiger wird im Flug langsamer (accel negativ, mindestens 35% der Startgeschwindigkeit).
- Bruno: Faustschlag mit Halten-zum-Laden (0,8 s, +70%).
- Nicht getestet (kein Godot hier), nur Klammern geprüft.

## Stufe 16: Figuren Gruppe 2
Brutus, Vex, Moss, Riko, Nyx haben jetzt Gesicht (Augenbrauen, Mund, Glanzpunkte), mehr Kleidung und Zubehör: Brutus Stachelpanzer, Vex Kapuze mit Schweif und Schal, Moss Holzgürtel und Blätterkranz, Riko Gürtel und Rucksack, Nyx Umhang mit Eiskristallen. Nicht getestet (kein Godot hier), nur Klammern geprüft.

## Stufe 17: Figuren Gruppe 3
Pip, Tika, Bruno, Gus, Lumi mit Gesicht (Augenbrauen, Mund, Glanzpunkte), mehr Kleidung und Zubehör. Tika: Schal, geschlitzte Katzenaugen, Streifenschwanz. Bruno: Bauchstreifen und Krallen. Gus: Bart, Mantelrevers, Hut. Lumi: Leuchtpunkte am Rock und freundliches Gesicht. Nicht getestet (kein Godot hier), nur Klammern geprüft.

## Stufe 18: Menü überarbeitet
- Untere Leiste: höhere Tabs, die aktive Seite leuchtet in ihrer eigenen Farbe (gold, rot, lila, blau, grün, orange).
- Modus-Kacheln in der Farbe des Modus (gewählt hell, sonst abgedunkelt).
- Über SPIELEN steht eine Namensplakette mit Brawler, Rolle und Pokalen; ein Tipp darauf öffnet die Brawler-Seite.
- Nicht getestet (kein Godot hier), nur Klammern geprüft. Das ist ein erster Schritt; größere Umbauten (Seitenleisten, Brawler-Seite mit großer Figur) folgen nach deinem Feedback.

## Stufe 19: Spielgefühl (Treffer)
- Treffer schubsen den Getroffenen leicht weg (bis 3 Einheiten, je nach Schaden).
- Große Treffer (ab 1500 Schaden) zeigen große Zahlen; wenn du triffst, wackelt die Kamera leicht (stärker bei großen Treffern).
- Beim Besiegen eines Gegners durch dich gibt es einen kurzen Stillstand (0,07 s). Wird mit den Einstellungen „Bildschirmwackeln" und „Blitze reduzieren" abgeschaltet.
- Nicht getestet (kein Godot hier), nur Klammern geprüft. Tempo und Werte lassen sich ohne Testlauf nicht sinnvoll abstimmen.

## Stufe 20: Farbkorrektur
- Arena: Sättigung +20%, Kontrast +6%, Helligkeit +2% (Environment.adjustment). Nicht getestet (kein Godot hier).

## Stufe 20b: Lichtkerne der Projektile entfernt
- In projectile.gd sind die hellen Innenkugeln (Lichtkern) von 5 Projektilformen entfernt. Die Form, Farbe und der Teamring bleiben. Nicht getestet (kein Godot hier).

## Stufe 21: fünf Brawler entfernt
- Entfernt: Dorn, Rivet, Bruno, Joker, Gus (Werte, Modelle, Tests). Es gibt jetzt 40 Brawler. Tika bleibt.
- Aufgelöst, weil Mitglieder fehlen: Wildwuchs, Hafenbande, Schrottplatz-Crew, Nachtmarkt. Die übrigen Brawler (Moss, Pip, Marlo, Pogo, Torque, Vesper, Mull) haben kein Trio mehr und werden in der Brawler-Liste ohne Trio-Farbe gezeigt.
- Startbrawler sind jetzt Bolt, Rocko, Mira und Flare (vorher Dorn statt Flare).
- Schwachwände (Tresor-/Kistenwände) kann jetzt jeder Kämpfer beschädigen, vorher nur Rivet.
- Alte Spielstände mit Pokalen der entfernten Brawler bleiben ladbar; eine entfernte Auswahl fällt auf Bolt zurück.
- Nicht getestet (kein Godot hier), nur Klammern geprüft.

## Stufe 22: Modus-Liste und Kartenwahl
- Spielen-Seite: Die Modi stehen untereinander in einer scrollbaren Liste (Name und Teamgröße: Solo, Duo, 3 gegen 3).
- Die Kartenwahl mit großer Vorschau (150 px) und Pfeilen sitzt rechts im Infofeld unter dem Modus-Text.
- Nicht getestet (kein Godot hier), nur Klammern geprüft.

## Stufe 22b: Karten als Liste
- Die Kartenwahl ist eine scrollbare Liste untereinander (Zufällig und alle Welten) neben der Vorschau; die gewählte Karte leuchtet. Die Pfeile entfallen. Nicht getestet (kein Godot hier).


## Stufe 23: Garrick (erstes importiertes 3D-Modell)
- Neuer Brawler **Garrick** (Schwertwächter, Tank). Das Modell kommt aus `models/garrick.glb` (KI-erzeugt aus eigenem Konzept, Normalen nachträglich ergänzt). Es bekam ein selbst erzeugtes Skelett (11 Knochen: hips, chest, head, je Seite Schulter/Ellbogen/Oberschenkel/Knie), die Gewichte sind aus der Form berechnet (nicht von Hand gepinselt). Die vorhandene Animation (Laufen, Schlag, Super, Treffer, Sieg) schreibt in unsichtbare Platzhalter und `_apply_garrick_pose` in `brawler_model.gd` setzt daraus die Knochen. Grenzen: bei sehr großen Armbewegungen kann sich die Haut an den Schultern leicht strecken.
- Neuer Shader `shaders/toon_tex.gdshader` (Toon-Licht mit Textur, Treffer-Blitz) plus die bekannte Outline.
- Angriff **Schwertwelle**: durchschlagender Sichelbogen (neue Geschossform `crescent`), Taste halten lädt Schaden auf. Super **Schildwall** (Radius 4,5, 4 s, 50 % weniger Schaden für dich und Verbündete). Gadgets: Ausfallschritt, Schildstoß. Star-Powers: Plattenpanzer, Scharfe Klinge.
- Garrick ist von Anfang an freigeschaltet (auch in bestehenden Spielständen). Alle anderen Brawler bleiben unverändert. Jetzt 41 Brawler.
- Nicht getestet (kein Godot hier). Beim ersten Start prüfen: Modell sichtbar? Blickrichtung (nach vorn)? Größe? Outline-Dicke? Helligkeit (`bright` im Shader)?
