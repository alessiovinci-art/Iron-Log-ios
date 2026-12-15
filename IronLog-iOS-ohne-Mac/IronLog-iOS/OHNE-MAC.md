# Iron Log ohne Mac auf dem iPhone installieren

Der kostenlose Weg besteht aus zwei Teilen:

1. **GitHub Actions** baut die App auf einem macOS-Cloud-Rechner und liefert
   eine unsignierte Datei `IronLog-unsigned.ipa`.
2. **SideStore** signiert diese IPA mit deiner kostenlosen Apple-ID und
   installiert sie als echte App auf deinem iPhone.

Du brauchst dafür **keinen Mac**. Für die einmalige Einrichtung von SideStore
brauchst du aber einen Windows-PC, Linux-Computer oder ein Chromebook und ein
USB-Kabel. Danach kann SideStore die App direkt auf dem iPhone erneuern.

> Wichtig: Mit einer kostenlosen Apple-ID läuft die Signatur nach 7 Tagen ab.
> Öffne vorher SideStore im WLAN, aktiviere LocalDevVPN und tippe auf
> **Refresh All**. SideStore selbst zählt als eine der maximal drei gleichzeitig
> aktiven, selbst signierten Apps.

## Teil 1: IPA mit GitHub bauen

1. Erstelle ein kostenloses Konto auf <https://github.com>, falls du noch
   keines hast.
2. Erstelle ein neues Repository, z. B. `iron-log-ios`. Ein privates
   Repository ist empfehlenswert.
3. Lade den **Inhalt** dieses Ordners in das Repository hoch. Wichtig: Der
   Ordner `.github` muss ebenfalls hochgeladen werden; er enthält den
   automatischen Build.
4. Öffne im Repository den Reiter **Actions**.
5. Wähle links **Iron Log – unsigned IPA bauen** und klicke auf
   **Run workflow**.
6. Warte, bis der Lauf grün abgeschlossen ist.
7. Öffne den Lauf und lade unten unter **Artifacts** die Datei
   `IronLog-unsigned-ipa` herunter. Darin liegt `IronLog-unsigned.ipa`.
8. Übertrage die IPA auf dein iPhone, z. B. über iCloud Drive, und speichere
   sie in der Dateien-App.

Falls GitHub beim Hochladen den versteckten Ordner `.github` auslässt, lade
die ZIP-Datei nicht einfach als eine Datei hoch. Entpacke sie zuerst und lade
alle enthaltenen Dateien und Ordner einzeln bzw. per Drag-and-drop hoch.

## Teil 2: SideStore einmalig einrichten

Folge der aktuellen offiziellen Anleitung unter
<https://docs.sidestore.io>. Kurzfassung:

1. Installiere **LocalDevVPN** aus dem App Store auf dem iPhone und verbinde
   es, wenn SideStore installiert, aktualisiert oder erneuert.
2. Installiere **iloader** auf deinem Windows-/Linux-Computer von der
   offiziellen SideStore-Anleitung.
3. Verbinde das iPhone per USB, entsperre es und tippe auf **Vertrauen**.
4. Melde dich in iloader mit deiner Apple-ID an, wähle dein iPhone und
   **Install SideStore (Stable)**. Gib den Apple-Bestätigungscode ein, falls
   er verlangt wird.
5. Auf dem iPhone: **Einstellungen → Allgemein → VPN & Geräteverwaltung**,
   deine Apple-ID auswählen und vertrauen.
6. **Einstellungen → Datenschutz & Sicherheit → Entwicklermodus** aktivieren
   und das iPhone neu starten.
7. LocalDevVPN verbinden, SideStore öffnen und mit derselben Apple-ID
   anmelden.
8. In SideStore unter **My Apps** einmal **Refresh All** ausführen.

Gib deine Apple-ID-Daten nur in den offiziellen Tools ein, niemals auf einer
unbekannten Website, die eine kostenlose App-Installation ohne Computer
verspricht.

## Teil 3: Iron Log installieren

1. LocalDevVPN auf dem iPhone verbinden und WLAN eingeschaltet lassen.
2. SideStore öffnen → **My Apps** → **+**.
3. `IronLog-unsigned.ipa` aus der Dateien-App auswählen.
4. Warten, bis SideStore die App signiert und installiert hat.
5. Iron Log erscheint mit eigenem Icon auf dem Home-Bildschirm und läuft
   offline als installierte App.

## Alle 7 Tage erneuern

1. WLAN einschalten und LocalDevVPN verbinden.
2. SideStore öffnen.
3. **My Apps → Refresh All** tippen.

Das erneuert die Signatur, ohne die App neu zu installieren. Trainingsdaten
bleiben dabei erhalten. Erstelle trotzdem gelegentlich in Iron Log unter
**Profil → Backup exportieren** ein Backup.

## Wenn du gar keinen Computer hast

Dann ist der kostenlose SideStore-Weg für die Ersteinrichtung nicht möglich.
Die sauberen Alternativen sind:

- einmalig einen Windows-/Linux-Computer von jemandem benutzen;
- ein kostenpflichtiges Apple-Developer-Konto plus Cloud-Build und TestFlight;
- einen Cloud-Mac mieten.

Websites, die eine Installation ganz ohne Computer und ohne dein eigenes
Apple-Developer-Konto versprechen, signieren meist mit fremden Zertifikaten.
Davon ist abzuraten: Die App kann jederzeit widerrufen werden und die Herkunft
ist nicht vertrauenswürdig.
