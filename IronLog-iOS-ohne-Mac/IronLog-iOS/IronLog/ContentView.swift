import HealthKit
import SwiftUI
import UIKit
import WebKit
import UserNotifications

struct ContentView: View {
    var body: some View {
        IronLogWebView()
            .ignoresSafeArea()
            .background(Color(red: 0.08, green: 0.07, blue: 0.06))
    }
}

/// Native iOS shell for Iron Log.
/// The complete training app is bundled in the app package (`iron_log.html`),
/// runs offline, and stores its data locally in the app's WebKit data store.
/// This is not a remote website or a home-screen web link.
struct IronLogWebView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.userContentController.add(context.coordinator, name: "ironLog")

        let webView = WKWebView(frame: .zero, configuration: configuration)
        context.coordinator.webViewRef = webView
        UNUserNotificationCenter.current().delegate = context.coordinator
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = false
        webView.scrollView.bounces = true
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.08, green: 0.07, blue: 0.06, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor

        if let url = Bundle.main.url(forResource: "iron_log", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else {
            webView.loadHTMLString(
                "<html><body style='font-family:-apple-system;padding:40px'><h1>Iron Log</h1><p>Die App-Datei fehlt im Bundle.</p></body></html>",
                baseURL: nil
            )
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, UNUserNotificationCenterDelegate {
        weak var webViewRef: WKWebView?
        private static let restNotificationID = "ironlog.restTimer"
        // MARK: - JavaScript dialogs

        func webView(
            _ webView: WKWebView,
            runJavaScriptAlertPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping () -> Void
        ) {
            let alert = UIAlertController(title: "Iron Log", message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
            present(alert, from: webView) {
                completionHandler()
            }
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptConfirmPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (Bool) -> Void
        ) {
            let alert = UIAlertController(title: "Iron Log", message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Abbrechen", style: .cancel) { _ in completionHandler(false) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
            present(alert, from: webView) {
                completionHandler(false)
            }
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptTextInputPanelWithPrompt prompt: String,
            defaultText: String?,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (String?) -> Void
        ) {
            let alert = UIAlertController(title: "Iron Log", message: prompt, preferredStyle: .alert)
            alert.addTextField { $0.text = defaultText }
            alert.addAction(UIAlertAction(title: "Abbrechen", style: .cancel) { _ in completionHandler(nil) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                completionHandler(alert.textFields?.first?.text)
            })
            present(alert, from: webView) {
                completionHandler(nil)
            }
        }

        // MARK: - Native bridge (backup export + haptics)

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == "ironLog",
                  let body = message.body as? [String: Any],
                  let type = body["type"] as? String else { return }

            switch type {
            case "haptic":
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
            case "scheduleRestNotification":
                let seconds = (body["seconds"] as? NSNumber)?.doubleValue ?? 0
                let exercise = (body["exercise"] as? String) ?? ""
                scheduleRestNotification(seconds: seconds, exercise: exercise)
            case "cancelRestNotification":
                UNUserNotificationCenter.current()
                    .removePendingNotificationRequests(withIdentifiers: [Self.restNotificationID])
            case "autoBackup":
                guard let content = body["content"] as? String else {
                    reportAutoBackup(success: false)
                    return
                }
                writeAutoBackup(content: content)
            case "export":
                guard let content = body["content"] as? String else { return }
                let filename = (body["filename"] as? String) ?? "iron-log-backup.json"
                exportBackup(content: content, filename: filename, from: message.webView)
            case "healthWorkout":
                saveHealthWorkout(body: body)
            case "healthAuthRequest":
                requestHealthAuthorization()
            case "healthAuthStatus":
                reportHealthAuthStatus()
            default:
                break
            }
        }

        // MARK: - Rest timer notification (works with locked iPhone)

        private func scheduleRestNotification(seconds: Double, exercise: String) {
            guard seconds > 0 else { return }
            let center = UNUserNotificationCenter.current()
            center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                guard granted else { return }
                let content = UNMutableNotificationContent()
                content.title = "Pause vorbei"
                content.body = exercise.isEmpty
                    ? "Weiter geht's mit dem nächsten Satz."
                    : "Weiter: \(exercise)"
                content.sound = .default
                let trigger = UNTimeIntervalNotificationTrigger(
                    timeInterval: max(1, seconds), repeats: false
                )
                let request = UNNotificationRequest(
                    identifier: Self.restNotificationID, content: content, trigger: trigger
                )
                // Same identifier replaces any previous pending request (+30s reschedule).
                center.add(request)
            }
        }

        /// App in foreground: in-app timer already shows/haptics, suppress banner+sound.
        func userNotificationCenter(
            _ center: UNUserNotificationCenter,
            willPresent notification: UNNotification,
            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
        ) {
            completionHandler([])
        }

        // MARK: - Automatic backup into Documents (visible in Files app)

        // MARK: - Apple Health (write-only)

        /// Writes one finished training session to Apple Health.
        /// Write-only by design: authorization is requested for sharing
        /// workouts only, nothing is ever read from HealthKit.
        /// Every failure is logged silently and never blocks the app —
        /// e.g. if the user declines permission or the HealthKit
        /// entitlement was stripped during re-signing.
        private let healthStore = HKHealthStore()

        /// Current write-authorization status for workouts.
        /// Write-only: this never reads health data.
        private func healthAuthorizationStatus() -> String {
            guard HKHealthStore.isHealthDataAvailable() else { return "unavailable" }
            switch healthStore.authorizationStatus(for: HKObjectType.workoutType()) {
            case .notDetermined:
                return "notDetermined"
            case .sharingAuthorized:
                return "sharingAuthorized"
            case .sharingDenied:
                return "sharingDenied"
            @unknown default:
                return "unavailable"
            }
        }

        private func reportHealthAuthStatus() {
            let status = healthAuthorizationStatus()
            DispatchQueue.main.async { [weak self] in
                self?.webViewRef?.evaluateJavaScript(
                    "window.__healthAuthResult && window.__healthAuthResult('\(status)')",
                    completionHandler: nil
                )
            }
        }

        /// Settings button: asks iOS for write permission (workouts only).
        /// iOS shows the dialog once; afterwards the status is reported back
        /// so the settings row can show Verbunden/Abgelehnt.
        private func requestHealthAuthorization() {
            guard HKHealthStore.isHealthDataAvailable() else {
                reportHealthAuthStatus()
                return
            }
            healthStore.requestAuthorization(toShare: [HKObjectType.workoutType()], read: []) { [weak self] _, error in
                if let error {
                    NSLog("Iron Log Health: authorization error \(error.localizedDescription)")
                }
                self?.reportHealthAuthStatus()
            }
        }

        private func saveHealthWorkout(body: [String: Any]) {
            guard HKHealthStore.isHealthDataAvailable(),
                  let startText = body["start"] as? String,
                  let endText = body["end"] as? String else {
                NSLog("Iron Log Health: unavailable or missing dates")
                return
            }
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            let fallbackFormatter = ISO8601DateFormatter()
            fallbackFormatter.formatOptions = [.withInternetDateTime]
            guard let start = formatter.date(from: startText) ?? fallbackFormatter.date(from: startText),
                  let end = formatter.date(from: endText) ?? fallbackFormatter.date(from: endText),
                  end > start else {
                NSLog("Iron Log Health: invalid workout dates")
                return
            }
            let label = (body["label"] as? String) ?? "Krafttraining"

            let workoutType = HKObjectType.workoutType()
            healthStore.requestAuthorization(toShare: [workoutType], read: []) { [weak self] granted, error in
                guard let self else { return }
                if let error {
                    NSLog("Iron Log Health: authorization error \(error.localizedDescription)")
                    return
                }
                guard granted else {
                    NSLog("Iron Log Health: write permission not granted")
                    return
                }
                let configuration = HKWorkoutConfiguration()
                configuration.activityType = .functionalStrengthTraining
                configuration.locationType = .indoor
                let builder = HKWorkoutBuilder(healthStore: self.healthStore, configuration: configuration, device: .local())
                builder.beginCollection(withStart: start) { success, error in
                    guard success else {
                        NSLog("Iron Log Health: beginCollection failed \(error?.localizedDescription ?? "unknown")")
                        return
                    }
                    builder.addMetadata(
                        [
                            HKMetadataKeyIndoorWorkout: true,
                            HKMetadataKeyWorkoutBrandName: "Iron Log",
                            "IronLogLabel": label
                        ]
                    ) { _, _ in
                        builder.endCollection(withEnd: end) { success, error in
                            guard success else {
                                NSLog("Iron Log Health: endCollection failed \(error?.localizedDescription ?? "unknown")")
                                return
                            }
                            builder.finishWorkout { workout, error in
                                if let error {
                                    NSLog("Iron Log Health: finishWorkout failed \(error.localizedDescription)")
                                } else if workout != nil {
                                    NSLog("Iron Log Health: workout saved (\(label))")
                                }
                            }
                        }
                    }
                }
            }
        }

        private func writeAutoBackup(content: String) {
            DispatchQueue.global(qos: .utility).async { [weak self] in
                var success = false
                if let documents = FileManager.default.urls(
                    for: .documentDirectory, in: .userDomainMask
                ).first {
                    let main = documents.appendingPathComponent("IronLog-Backup.json")
                    do {
                        try content.write(to: main, atomically: true, encoding: .utf8)
                        success = true
                        // Keep one dated copy per day as extra safety.
                        let formatter = DateFormatter()
                        formatter.dateFormat = "yyyy-MM-dd"
                        let dated = documents.appendingPathComponent(
                            "IronLog-Backup-\(formatter.string(from: Date())).json"
                        )
                        try? content.write(to: dated, atomically: true, encoding: .utf8)
                    } catch {
                        success = false
                    }
                }
                DispatchQueue.main.async { self?.reportAutoBackup(success: success) }
            }
        }

        private func reportAutoBackup(success: Bool) {
            webViewRef?.evaluateJavaScript(
                "window.__ironLogAutoBackupDone && window.__ironLogAutoBackupDone(\(success ? "true" : "false"))",
                completionHandler: nil
            )
        }

        private func exportBackup(content: String, filename: String, from webView: WKWebView?) {
            let safeFilename = filename.replacingOccurrences(of: "/", with: "-")
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(safeFilename)
            do {
                try content.write(to: url, atomically: true, encoding: .utf8)
            } catch {
                return
            }
            let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
            if let popover = activity.popoverPresentationController, let webView {
                popover.sourceView = webView
                popover.sourceRect = CGRect(
                    x: webView.bounds.midX,
                    y: webView.bounds.midY,
                    width: 1,
                    height: 1
                )
            }
            present(activity, from: webView) {}
        }

        private func present(
            _ viewController: UIViewController,
            from webView: WKWebView?,
            fallback: @escaping () -> Void
        ) {
            DispatchQueue.main.async {
                guard let presenter = Self.topViewController(from: webView) else {
                    fallback()
                    return
                }
                presenter.present(viewController, animated: true)
            }
        }

        private static func topViewController(from webView: WKWebView?) -> UIViewController? {
            var controller = webView?.window?.rootViewController
            if controller == nil {
                controller = UIApplication.shared.connectedScenes
                    .compactMap { $0 as? UIWindowScene }
                    .flatMap { $0.windows }
                    .first { $0.isKeyWindow }?
                    .rootViewController
            }
            while let presented = controller?.presentedViewController {
                controller = presented
            }
            return controller
        }
    }
}
