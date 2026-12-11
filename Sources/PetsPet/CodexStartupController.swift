import AppKit
import ApplicationServices
import PetsPetCore

struct CodexStartupWindow {
    let id: CGWindowID
    let frame: CGRect
}

enum CodexStartupContentState {
    case loading, ready, timedOut
}

/// These seams also let lifecycle checks exercise the real coordinator without opening or quitting Codex.
@MainActor struct CodexStartupEnvironment {
    var isRunning: () -> Bool
    var applicationURL: () -> URL?
    var open: (URL, [String]) async throws -> Void
    var mainWindow: () -> CodexStartupWindow?
    var isInterfaceReady: () async -> Bool = { false }

    static var live: Self {
        Self(isRunning: { !applications.isEmpty }, applicationURL: {
            NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.openai.codex")
                .flatMap { Bundle(url: $0)?.bundleIdentifier == "com.openai.codex" ? $0 : nil }
        }, open: { url, arguments in
            // The user may have opened Codex while answering the connection prompt.
            guard applications.isEmpty else { return }
            let config = NSWorkspace.OpenConfiguration()
            config.arguments = arguments
            config.activates = true
            _ = try await NSWorkspace.shared.openApplication(at: url, configuration: config)
        }, mainWindow: { mainWindow() }, isInterfaceReady: { await accessibleInterfaceReady() })
    }

    static func accessibleInterfaceReady() async -> Bool {
        guard AXIsProcessTrusted(), let app = applications.first else { return false }
        let pid = app.processIdentifier
        return await Task.detached(priority: .userInitiated) { CodexAccessibleReadiness.check(pid: pid) }.value
    }

    static func activeWindowFrame(for target: CodexStartupWindow) -> CGRect? {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier,
              let window = mainWindow(activePID: pid), window.id == target.id else { return nil }
        return window.frame
    }

    static func mainWindow(activePID: pid_t? = nil) -> CodexStartupWindow? {
        let pids = Set(applications.map(\.processIdentifier).filter { activePID == nil || $0 == activePID })
        guard !pids.isEmpty, let primary = NSScreen.screens.first else { return nil }
        // Window bounds remain available without screen recording or accessibility permission.
        // The list is front to back. Ignore pet panels, menus, minimized windows and helper processes.
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        for window in windows {
            guard let pid = window[kCGWindowOwnerPID as String] as? Int32, pids.contains(pid),
                  let id = window[kCGWindowNumber as String] as? CGWindowID,
                  window[kCGWindowLayer as String] as? Int == 0,
                  (window[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                  let bounds = window[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds), StartupLayout.valid(rect),
                  rect.width >= 300, rect.height >= 200 else { continue }
            let frame = CGRect(x: rect.minX, y: primary.frame.maxY - rect.maxY, width: rect.width, height: rect.height)
            return CodexStartupWindow(id: id, frame: frame)
        }
        return nil
    }

    private static var applications: [NSRunningApplication] {
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.openai.codex").filter { !$0.isTerminated }
    }
}

private enum CodexAccessibleReadiness {
    static func check(pid: pid_t) -> Bool {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.08)
        func value(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
            var raw: CFTypeRef?
            return AXUIElementCopyAttributeValue(element, name as CFString, &raw) == .success ? raw : nil
        }
        guard let windows = value(app, kAXWindowsAttribute) as? [AXUIElement] else { return false }
        let deadline = ProcessInfo.processInfo.systemUptime + 0.2
        var remaining = 600
        for window in windows {
            guard value(window, kAXMinimizedAttribute) as? Bool != true,
                  let rawSize = value(window, kAXSizeAttribute), CFGetTypeID(rawSize) == AXValueGetTypeID() else { continue }
            var size = CGSize.zero
            guard AXValueGetValue(rawSize as! AXValue, .cgSize, &size), size.width >= 300, size.height >= 200 else { continue }
            var nodes = [window], sawWebArea = false, sawEditor = false
            while let node = nodes.popLast(), remaining > 0, ProcessInfo.processInfo.systemUptime < deadline {
                remaining -= 1
                if value(node, "AXHidden") as? Bool == true { continue }
                let role = value(node, kAXRoleAttribute) as? String
                if role == "AXWebArea" { sawWebArea = true }
                if role == kAXTextAreaRole && value(node, kAXEnabledAttribute) as? Bool == true { sawEditor = true }
                if sawWebArea && sawEditor { return true }
                if let children = value(node, kAXChildrenAttribute) as? [AXUIElement] { nodes.append(contentsOf: children.reversed()) }
            }
        }
        return false
    }
}

@MainActor final class CodexStartupController {
    static let autoLaunchKey = "automaticallyLaunchCodex"
    static let animationKey = "startupAnimationEnabled"
    private static let clientExitedMessage = "Codex 在启动完成前已退出。请尝试手动打开 Codex，确认它能正常运行。"
    var onStart: (() -> Void)?
    var onFinish: ((Bool) -> Void)?
    var onError: ((String) -> Void)?
    var onWillLaunch: (() -> [String])?
    var onPlayAnimation: ((CodexStartupWindow, () -> CodexStartupContentState) async -> Void)?
    var interfaceReady: (() async -> Bool)?
    private(set) var isStarting = false
    var canStart: Bool { !isStarting && !environment.isRunning() }
    private var openingTask: Task<Void, Never>?
    private var waitingTask: Task<Void, Never>?
    private var playbackTask: Task<Void, Never>?
    private var generation = 0
    private let environment: CodexStartupEnvironment
    private let timeout: TimeInterval
    private let pollInterval: UInt64

    init(environment: CodexStartupEnvironment? = nil, timeout: TimeInterval = 30,
         pollInterval: UInt64 = 100_000_000) {
        self.environment = environment ?? .live; self.timeout = timeout; self.pollInterval = pollInterval
    }

    func start(enabled: Bool, animated: Bool, launchPreparation: (() -> [String])? = nil) {
        guard enabled, canStart else { return }
        guard let url = environment.applicationURL() else {
            onError?("未找到 Codex。请先安装 Codex Desktop，然后重新打开 Pet’s Pet。")
            return
        }
        // Resolve first-use connection consent before showing the noninteractive splash.
        isStarting = true
        generation += 1
        let current = generation
        let arguments = (launchPreparation ?? onWillLaunch)?() ?? []
        guard isStarting, generation == current else { return }
        let started = ProcessInfo.processInfo.systemUptime
        onStart?()
        openingTask = Task { [weak self] in
            guard let self else { return }
            do {
                try Task.checkCancellation()
                try await self.environment.open(url, arguments)
            } catch {
                guard !Task.isCancelled, self.generation == current else { return }
                self.finish(error: "未能打开 Codex。请检查应用是否仍在原来的位置，再通过重新打开 Pet’s Pet 重试。")
            }
        }
        waitingTask = Task { [weak self] in
            var observedProcess = false
            var contentState = CodexStartupContentState.loading
            while !Task.isCancelled {
                guard let self, self.generation == current, self.isStarting else { return }
                let running = self.environment.isRunning()
                if observedProcess && !running {
                    self.finish(error: Self.clientExitedMessage)
                    return
                }
                if running { observedProcess = true }
                if running, let window = self.environment.mainWindow() {
                    if animated, self.playbackTask == nil, let play = self.onPlayAnimation {
                        self.playbackTask = Task { await play(window) { contentState } }
                    }
                    let ready = await (self.interfaceReady ?? self.environment.isInterfaceReady)()
                    guard !Task.isCancelled, self.generation == current, self.isStarting else { return }
                    if ready, self.environment.mainWindow() != nil {
                        contentState = .ready
                        break
                    }
                }
                if ProcessInfo.processInfo.systemUptime - started >= self.timeout {
                    contentState = .timedOut
                    break
                }
                do { try await Task.sleep(nanoseconds: self.pollInterval) } catch { return }
            }
            guard let self, !Task.isCancelled, self.generation == current else { return }
            await self.playbackTask?.value
            guard !Task.isCancelled, self.generation == current else { return }
            if observedProcess && !self.environment.isRunning() {
                self.finish(error: Self.clientExitedMessage)
            } else if contentState == .timedOut {
                self.finish(error: "暂未确认 Codex 主界面已加载。若客户端仍在加载，可以继续等待；也可检查辅助功能权限或侧栏连接。")
            } else {
                self.finish()
            }
        }
    }

    func cancel() { if isStarting { finish(cancelled: true) } }

    private func finish(error: String? = nil, cancelled: Bool = false) {
        guard isStarting else { return }
        isStarting = false; generation += 1
        openingTask?.cancel(); openingTask = nil
        waitingTask?.cancel(); waitingTask = nil
        playbackTask?.cancel(); playbackTask = nil
        onFinish?(error == nil && !cancelled)
        if let error { onError?(error) }
    }
}
