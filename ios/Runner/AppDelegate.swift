
import Flutter
import UIKit
import UserNotifications
import AlarmKit
import SwiftUI
import Foundation

// MARK: - Alarm Metadata

@available(iOS 26.0, *)
struct MedicineAlarmMetadata: AlarmMetadata {
    let medicineName: String
}

@main
@objc class AppDelegate: FlutterAppDelegate,
    FlutterImplicitEngineDelegate {

    private var alarmChannel: FlutterMethodChannel?
    private var alarmTitles: [UUID: String] = [:]

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions:
            [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {

        UNUserNotificationCenter.current().delegate = self

        return super.application(
            application,
            didFinishLaunchingWithOptions: launchOptions
        )
    }

    func didInitializeImplicitFlutterEngine(
        _ engineBridge: FlutterImplicitEngineBridge
    ) {
        GeneratedPluginRegistrant.register(
            with: engineBridge.pluginRegistry
        )

        let registrar = engineBridge.pluginRegistry.registrar(
            forPlugin: "MedicineAlarmBridge"
        )

        alarmChannel = FlutterMethodChannel(
            name: "reminder_obat/alarm",
            binaryMessenger: registrar!.messenger()
        )

        alarmChannel?.setMethodCallHandler {
            [weak self] call, result in

            guard let self = self else {
                result(
                    FlutterError(
                        code: "UNAVAILABLE",
                        message: "Alarm service unavailable",
                        details: nil
                    )
                )
                return
            }

            guard #available(iOS 26.0, *) else {
                result(
                    FlutterError(
                        code: "UNSUPPORTED_IOS",
                        message: "Alarm membutuhkan iOS 26 atau lebih baru.",
                        details: nil
                    )
                )
                return
            }

            Task { @MainActor in
                await self.handleAlarmMethod(
                    call: call,
                    result: result
                )
            }
        }
    }

    // MARK: - Method Channel

    @available(iOS 26.0, *)
    @MainActor
    private func handleAlarmMethod(
        call: FlutterMethodCall,
        result: @escaping FlutterResult
    ) async {

        do {
            switch call.method {

            case "requestPermission":

                let state = try await AlarmManager.shared
                    .requestAuthorization()

                result(state == .authorized)

            case "scheduleAlarm":

                guard
                    let args = call.arguments as? [String: Any],
                    let title = args["title"] as? String,
                    let timestamp = args["timestamp"] as? NSNumber
                else {
                    result(
                        FlutterError(
                            code: "INVALID_ARGUMENT",
                            message: "Data alarm tidak lengkap.",
                            details: nil
                        )
                    )
                    return
                }

                let id = UUID()

                let date = Date(
                    timeIntervalSince1970:
                        timestamp.doubleValue / 1000
                )

                let repeating =
                    args["repeating"] as? Bool ?? false

                try await scheduleMedicineAlarm(
                    id: id,
                    title: title,
                    date: date,
                    repeating: repeating
                )

                result(id.uuidString)

                case "cancelAlarm":

                guard
                    let args = call.arguments as? [String: Any],
                    let idString = args["id"] as? String,
                    let id = UUID(uuidString: idString)
                else {
                    result(
                        FlutterError(
                            code: "INVALID_ID",
                            message: "ID alarm tidak valid.",
                            details: nil
                        )
                    )
                    return
                }

                try AlarmManager.shared.cancel(id: id)

                result(true)

            case "getAlarms":

                let alarms = try AlarmManager.shared.alarms

                result(
                    alarms.map { $0.id.uuidString }
                )
    
            case "getAlertingAlarms":

                let alarms = try AlarmManager.shared.alarms

                let alertingAlarms = alarms
                    .filter { $0.state == .alerting }
                    .map { alarm -> [String: String] in
                        [
                            "id": alarm.id.uuidString,
                            "title": alarmTitles[alarm.id]
                                ?? "Pengingat Minum Obat"
                        ]
                    }

                for alarm in alarms {
                    print(
                        "[AlarmTest] ID: \(alarm.id) | State: \(alarm.state)"
                    )
                }

                result(alertingAlarms)

            case "stopAlarm", "snoozeAlarm":

                guard
                    let args = call.arguments as? [String: Any],
                    let idString = args["id"] as? String,
                    let id = UUID(uuidString: idString)
                else {
                    result(
                        FlutterError(
                            code: "INVALID_ID",
                            message: "ID alarm tidak valid.",
                            details: nil
                        )
                    )
                    return
                }

                if call.method == "stopAlarm" {

                    try AlarmManager.shared.stop(id: id)

                    print("[AlarmKit] Stopped: \(id)")

                } else {

                    try AlarmManager.shared.countdown(id: id)

                    print("[AlarmKit] Snoozed: \(id)")
                }

                result(true)

            default:
                result(FlutterMethodNotImplemented)
            }
        } catch {
            print("[AlarmKit] Error: \(error)")

            result(
                FlutterError(
                    code: "ALARM_ERROR",
                    message: error.localizedDescription,
                    details: String(describing: error)
                )
            )
        }
    }

    // MARK: - Schedule Alarm

    @available(iOS 26.0, *)
    private func scheduleMedicineAlarm(
        id: UUID,
        title: String,
        date: Date,
        repeating: Bool
    ) async throws {

        let manager = AlarmManager.shared

        print("[AlarmTest] Authorization: \(manager.authorizationState)")
        print("[AlarmTest] Current time: \(Date())")
        print("[AlarmTest] Scheduled time: \(date)")

        let stopButton = AlarmButton(
            text: "Matikan",
            textColor: .white,
            systemImageName: "stop.circle.fill"
        )

        let alert = AlarmPresentation.Alert(
            title: LocalizedStringResource(
                stringLiteral: title
            ),
            stopButton: stopButton
        )

        let presentation = AlarmPresentation(
            alert: alert
        )

        let attributes = AlarmAttributes<MedicineAlarmMetadata>(
            presentation: presentation,
            metadata: MedicineAlarmMetadata(
                medicineName: title
            ),
            tintColor: .orange
        )

        let configuration =
            AlarmManager.AlarmConfiguration<MedicineAlarmMetadata>(
                schedule: .fixed(date),
                attributes: attributes,
                sound: .default
            )

        let alarm = try await manager.schedule(
            id: id,
            configuration: configuration
        )

        alarmTitles[id] = title

        print("[AlarmTest] ID: \(alarm.id)")
        print("[AlarmTest] State: \(alarm.state)")
        print("[AlarmTest] Default system sound enabled")
    }
}
