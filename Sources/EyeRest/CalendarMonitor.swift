import EventKit
import EyeRestCore
import Foundation

public struct ActiveCalendarEvent: Equatable, Sendable {
    public let title: String
    public let searchText: String
    public let startDate: Date
    public let endDate: Date
}

@MainActor
public final class CalendarMonitor {
    private let store = EKEventStore()
    private var lastFetchAt: Date?
    private var cachedEvents: [ActiveCalendarEvent] = []
    private var isRequestingAccess = false

    public var authorizationStatus: EKAuthorizationStatus {
        EKEventStore.authorizationStatus(for: .event)
    }

    public var isAuthorized: Bool {
        if #available(macOS 14.0, *) {
            return authorizationStatus == .fullAccess
        } else {
            return authorizationStatus == .authorized
        }
    }

    public var statusText: String {
        switch authorizationStatus {
        case .notDetermined: return "未授权"
        case .restricted: return "受限制"
        case .denied: return "已拒绝"
        default: return isAuthorized ? "已授权" : "不可用"
        }
    }

    public func requestAccessIfNeeded(completion: @escaping @MainActor (Bool) -> Void) {
        if isAuthorized {
            completion(true)
            return
        }
        guard authorizationStatus == .notDetermined, !isRequestingAccess else {
            completion(false)
            return
        }
        isRequestingAccess = true
        let storeRef = self.store
        Task { [weak self] in
            let granted = await Self.requestEventsAccess(store: storeRef)
            self?.isRequestingAccess = false
            self?.lastFetchAt = nil
            completion(granted)
        }
    }

    private nonisolated static func requestEventsAccess(store: EKEventStore) async -> Bool {
        if #available(macOS 14.0, *) {
            return (try? await store.requestFullAccessToEvents()) ?? false
        } else {
            return await withCheckedContinuation { continuation in
                store.requestAccess(to: .event) { granted, _ in
                    continuation.resume(returning: granted)
                }
            }
        }
    }

    public func activeEvent(
        autoPauseTokens: [String],
        focusTokens: [String],
        forceRefresh: Bool = false,
        now: Date = Date()
    ) -> ActiveCalendarEvent? {
        guard isAuthorized else {
            cachedEvents = []
            lastFetchAt = nil
            return nil
        }

        if forceRefresh || lastFetchAt == nil || now.timeIntervalSince(lastFetchAt!) >= 60 {
            lastFetchAt = now
            let predicate = store.predicateForEvents(
                withStart: now.addingTimeInterval(-60),
                end: now.addingTimeInterval(60),
                calendars: nil
            )
            let raw = store.events(matching: predicate)
            cachedEvents = raw.compactMap { event in
                guard !event.isAllDay,
                      event.status != .canceled,
                      let start = event.startDate,
                      let end = event.endDate,
                      start <= now,
                      end > now else { return nil }
                let title = (event.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let notes = (event.notes ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let loc = (event.location ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let cal = (event.calendar?.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let search = [title, loc, cal, notes].filter { !$0.isEmpty }.joined(separator: " ")
                return ActiveCalendarEvent(
                    title: title.isEmpty ? "当前日程" : title,
                    searchText: search,
                    startDate: start,
                    endDate: end
                )
            }
        }

        let current = cachedEvents.filter { $0.startDate <= now && $0.endDate > now }
        guard !current.isEmpty else { return nil }

        // Priority: autoPause match > focus match > first active event
        if let pauseMatch = current.first(where: { AutomationPolicyEvaluator.matchesText($0.searchText, tokens: autoPauseTokens) }) {
            return pauseMatch
        }
        if let focusMatch = current.first(where: { AutomationPolicyEvaluator.matchesText($0.searchText, tokens: focusTokens) }) {
            return focusMatch
        }
        return current.first
    }

    public func invalidateCache() {
        lastFetchAt = nil
    }
}
