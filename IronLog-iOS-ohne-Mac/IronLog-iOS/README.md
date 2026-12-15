# Iron Log – iOS-App

Dies ist ein echtes Xcode-Projekt für iPhone und iPad. Die App wird als
installierbare iOS-App gebaut, hat ein eigenes App-Icon, läuft offline und
ist **keine** Verlinkung auf eine Website und kein Home-Screen-Lesezeichen.

Die komplette Iron-Log-Oberfläche ist in der App gebündelt
(`IronLog/iron_log.html`) und wird in einer nativen SwiftUI-App angezeigt.
Trainingsdaten werden lokal in der App gespeichert. Der Backup-Export nutzt
das native iOS-Teilen-Menü, und der Pausentimer löst am Ende eine native
Haptik aus.

## Ohne Mac

Siehe [OHNE-MAC.md](OHNE-MAC.md): GitHub Actions baut die IPA in der Cloud, SideStore signiert und installiert sie mit deiner kostenlosen Apple-ID.

## Auf dem eigenen iPhone installieren

Voraussetzung: ein Mac mit Xcode. Eine fertige, signierte App kann nur mit
deiner Apple-ID bzw. deinem Apple-Developer-Team erstellt werden.

1. `IronLog.xcodeproj` in Xcode öffnen.
2. Links das Projekt **IronLog** und danach das Target **IronLog** auswählen.
3. Unter **Signing & Capabilities** bei **Team** deine Apple-ID bzw. dein
   Personal Team auswählen. Falls nötig, zuerst in
   **Xcode → Settings → Accounts** mit deiner Apple-ID anmelden.
4. Falls Xcode die Bundle-ID ablehnt, `com.alessio.ironlog` durch eine
   eindeutige eigene ID ersetzen, z. B. `com.deinname.ironlog2026`.
5. iPhone per Kabel mit dem Mac verbinden, auf dem iPhone **Vertrauen**
   bestätigen und ggf. unter **Einstellungen → Datenschutz & Sicherheit →
   Entwicklermodus** den Entwicklermodus aktivieren.
6. In Xcode oben dein iPhone als Ziel auswählen und auf **Run** (▶) klicken.
7. Falls iOS nach dem ersten Start eine Vertrauensbestätigung verlangt:
   **Einstellungen → Allgemein → VPN & Geräteverwaltung** öffnen und die
   Entwickler-App vertrauen.

## Wichtig zur kostenlosen Apple-ID

Mit einer kostenlosen Apple-ID (Personal Team) kannst du die App auf deinem
eigenen iPhone installieren. Das von Apple ausgestellte Profil läuft jedoch
nach **7 Tagen** ab; danach startet die App erst wieder, wenn du sie in Xcode
erneut auf das iPhone lädst. Deine lokal gespeicherten Daten bleiben beim
erneuten Installieren über Xcode in der Regel erhalten, ein Backup über
**Profil → Backup exportieren** ist trotzdem sinnvoll.

Für eine dauerhafte Installation ohne wöchentliches Erneuern, TestFlight oder
eine Veröffentlichung im App Store ist eine Mitgliedschaft im Apple Developer
Program nötig.

## Technische Eckdaten

- SwiftUI-App, iOS 16 oder neuer
- iPhone und iPad
- Offline, keine Serververbindung
- Lokale Datenspeicherung in der App
- Eigenes App-Icon
- Native Dialoge, Teilen-Menü für Backups und Haptik beim Pausentimer
