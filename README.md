# Caffeinator

Caffeinator ist eine App für die macOS-Menüleiste. Sie steuert das Systemprogramm `caffeinate` und hält den Mac wach.

## Symbole

| Symbol | Bedeutung |
|---|---|
| Volle Kaffeetasse | `caffeinate` läuft. |
| Leere Kaffeetasse | `caffeinate` läuft nicht. |

Die Symbole zeigen nur den `caffeinate`-Prozess, den Caffeinator selbst startet.

## Menü

- **Status:** zeigt den laufenden Befehl, z. B. `caffeinate -d`.
- **Starten / Stoppen:** schaltet `caffeinate` ein oder aus.
- **Parameter:** wählt die Optionen von `caffeinate`. Mindestens 1 Option bleibt aktiv.
  - `-d` Bildschirm wach halten (Standard)
  - `-i` Ruhezustand bei Inaktivität verhindern
  - `-m` Festplatte wach halten
  - `-s` System wach halten (nur Netzbetrieb)
  - `-u` Benutzeraktivität melden
- **Dauer (`-t`):** unbegrenzt, 15 Min, 30 Min, 1 h, 2 h, 4 h oder 8 h.
- **Beim Anmelden starten:** startet Caffeinator nach dem Anmelden.
- **Beenden:** beendet Caffeinator und `caffeinate`.

Wenn `caffeinate` läuft, startet eine Änderung der Parameter es mit den neuen Werten neu. Die Dauer beginnt dann wieder bei 0.

Caffeinator speichert die Parameter und den Zustand (an/aus) für den nächsten Start. Caffeinator startet `caffeinate` mit `-w <PID>`. Wenn Caffeinator abstürzt, endet `caffeinate` deshalb ebenfalls.

## Voraussetzungen

- macOS 13 oder neuer
- Xcode oder die Xcode Command Line Tools (`swiftc`)

## Bauen und installieren

1. Führe `./build.sh` aus.
2. Beende eine laufende Caffeinator-Instanz über ihr Menü.
3. Führe `rm -rf /Applications/Caffeinator.app` aus.
4. Führe `cp -R build/Caffeinator.app /Applications/` aus.
5. Öffne `/Applications/Caffeinator.app`.

Installiere die App in `/Applications`, bevor du „Beim Anmelden starten“ einschaltest. macOS speichert den Pfad der App.

## Aufbau

- `Sources/main.swift`: die gesamte App (AppKit, ohne Xcode-Projekt)
- `build.sh`: baut `build/Caffeinator.app`, schreibt die `Info.plist` und signiert ad hoc
