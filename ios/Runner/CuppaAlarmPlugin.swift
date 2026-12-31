/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    CuppaAlarmPlugin.swift
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa AlarmKit Flutter plugin (iOS only)

import ActivityKit
import AlarmKit
import Flutter
import SwiftUI

@available(iOS 26.1, *)
struct CuppaAlarmMetadata: AlarmMetadata {}

/// Flutter MethodChannel plugin that schedules timer alerts as system alarms.
/// Requires iOS 26.1, the first version where the system provides the stop button.
class CuppaAlarmPlugin: NSObject, FlutterPlugin {
    static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "cuppa_alarm",
            binaryMessenger: registrar.messenger(),
        )
        registrar.addMethodCallDelegate(CuppaAlarmPlugin(), channel: channel)
    }

    func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard #available(iOS 26.1, *), !ProcessInfo.processInfo.isiOSAppOnMac else {
            result(call.method == "isAvailable" ? false : FlutterMethodNotImplemented)
            return
        }
        let args = call.arguments as? [String: Any] ?? [:]

        switch call.method {
        case "isAvailable":
            result(true)

        case "isDenied":
            result(AlarmManager.shared.authorizationState == .denied)

        case "requestAuthorization":
            Task { @MainActor in
                do {
                    result(try await AlarmManager.shared.requestAuthorization() == .authorized)
                } catch {
                    result(self.flutterError("AUTHORIZATION_FAILED", error))
                }
            }

        case "schedule":
            guard let id = args["id"] as? Int,
                  let title = args["title"] as? String,
                  let fireTime = args["fireTime"] as? Int,
                  let color = args["color"] as? Int
            else {
                result(FlutterError(code: "INVALID_ARGS", message: nil, details: nil))
                return
            }
            Task { @MainActor in
                do {
                    try await self.schedule(id: id, title: title, fireTime: fireTime, color: color)
                    result(nil)
                } catch {
                    result(self.flutterError("SCHEDULE_FAILED", error))
                }
            }

        case "cancel":
            guard let id = args["id"] as? Int else {
                result(FlutterError(code: "INVALID_ARGS", message: nil, details: nil))
                return
            }
            // Throws if there is no such alarm
            try? AlarmManager.shared.cancel(id: alarmID(id))
            result(nil)

        case "cancelInactive":
            let activeIDs = (args["activeIDs"] as? [Int] ?? []).map(alarmID)
            // An alerting alarm is left for the user to stop
            for alarm in (try? AlarmManager.shared.alarms) ?? []
                where alarm.state != .alerting && !activeIDs.contains(alarm.id)
            {
                try? AlarmManager.shared.cancel(id: alarm.id)
            }
            result(nil)

        case "openSettings":
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
            result(nil)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    @available(iOS 26.1, *)
    @MainActor
    private func schedule(id: Int, title: String, fireTime: Int, color: Int) async throws {
        // Replace any alarm already set for this timer
        try? AlarmManager.shared.cancel(id: alarmID(id))

        // No countdown presentation, since Cuppa's Live Activity shows one
        let attributes = AlarmAttributes<CuppaAlarmMetadata>(
            presentation: AlarmPresentation(alert: .init(title: "\(title)")),
            tintColor: Color(
                red: Double((color >> 16) & 0xFF) / 255,
                green: Double((color >> 8) & 0xFF) / 255,
                blue: Double(color & 0xFF) / 255,
            ),
        )
        _ = try await AlarmManager.shared.schedule(
            id: alarmID(id),
            configuration: .alarm(
                schedule: .fixed(Date(timeIntervalSince1970: Double(fireTime) / 1000)),
                attributes: attributes,
            ),
        )
    }

    /// Fixed alarm ID for each timer, so alarms can be replaced after a relaunch
    private func alarmID(_ id: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", id))!
    }

    private func flutterError(_ code: String, _ error: Error) -> FlutterError {
        FlutterError(code: code, message: error.localizedDescription, details: nil)
    }
}
