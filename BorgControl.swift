import SwiftUI
import AppKit
import Darwin

// MARK: - Shell Helpers
func runShell(_ command: String) -> (output: String, exitCode: Int32) {
    let process = Process()
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = pipe
    // Use login shell to get full PATH (docker, etc.)
    process.arguments = ["-l", "-c", command]
    process.launchPath = "/bin/zsh"
    process.launch()
    process.waitUntilExit()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    let output = String(data: data, encoding: .utf8) ?? ""
    return (output, process.terminationStatus)
}

func runShellAsync(_ command: String, completion: @escaping (String, Int32) -> Void) {
    DispatchQueue.global(qos: .userInitiated).async {
        let result = runShell(command)
        DispatchQueue.main.async {
            completion(result.output, result.exitCode)
        }
    }
}

// MARK: - App State
class BorgState: ObservableObject {
    @Published var status: String = "Scanning..."
    @Published var isRunning: Bool = false
    @Published var isBusy: Bool = false
    @Published var gatewayStatus: String = "unknown"
    @Published var signalStatus: String = "unknown"
    
    let composePath = "\(NSHomeDirectory())/dev/openclaw"
    
    func checkStatus() {
        // Use simple docker ps — more reliable than compose ps
        runShellAsync("docker ps --format '{{.Names}} {{.Status}}' 2>/dev/null") { output, _ in
            let lines = output.components(separatedBy: "\n")
            
            var gwUp = false
            var sigUp = false
            
            for line in lines {
                if line.contains("openclaw-gateway") && line.lowercased().contains("up") {
                    gwUp = true
                }
                if line.contains("signal-cli") && line.lowercased().contains("up") {
                    sigUp = true
                }
            }
            
            self.gatewayStatus = gwUp ? "online" : "offline"
            self.signalStatus = sigUp ? "online" : "offline"
            self.isRunning = gwUp
            
            if gwUp && sigUp {
                self.status = "Collective Online"
            } else if gwUp {
                self.status = "Partial — Signal offline"
            } else {
                self.status = "Collective Offline"
            }
        }
    }
    
    func startAll() {
        isBusy = true
        status = "Assimilating..."
        
        runShellAsync("cd \(composePath) && docker compose up -d 2>&1") { _, code in
            self.isBusy = false
            if code != 0 {
                self.status = "Assimilation Failed"
            }
            self.checkStatus()
        }
    }
    
    func stopAll() {
        isBusy = true
        status = "Severing link..."
        
        runShellAsync("cd \(composePath) && docker compose down 2>&1") { _, code in
            self.isBusy = false
            if code != 0 {
                self.status = "Disconnect Failed"
            }
            self.checkStatus()
        }
    }
}

// MARK: - Borg UI
struct BorgControlView: View {
    @ObservedObject var state: BorgState
    
    var body: some View {
        VStack(spacing: 12) {
            // Header
            HStack(spacing: 14) {
                Group {
                    let facePath = Bundle.main.resourcePath.map { $0 + "/AvatarHiRes.png" } ?? ""
                    if let img = NSImage(contentsOfFile: facePath) {
                        Image(nsImage: img)
                            .resizable()
                            .interpolation(.high)
                            .frame(width: 90, height: 90)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.green.opacity(state.isRunning ? 0.6 : 0.2), lineWidth: 2))
                            .opacity(state.isRunning ? 1.0 : 0.4)
                            .shadow(color: state.isRunning ? .green.opacity(0.6) : .clear, radius: 8)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("LOCUKRIS")
                        .font(.system(size: 18, weight: .bold, design: .monospaced))
                        .foregroundColor(.green)
                    Text("OF BORG")
                        .font(.system(size: 18, weight: .bold, design: .monospaced))
                        .foregroundColor(.green)
                    Text(state.status)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.green.opacity(0.7))
                }
                Spacer()
            }
            .frame(maxWidth: .infinity)
            
            Divider()
                .background(Color.green.opacity(0.3))
            
            // Status indicators
            VStack(spacing: 6) {
                StatusRow(label: "Gateway", status: state.gatewayStatus)
                StatusRow(label: "Signal", status: state.signalStatus)
            }
            
            Divider()
                .background(Color.green.opacity(0.3))
            
            // Buttons
            HStack(spacing: 12) {
                Button(action: { state.startAll() }) {
                    HStack {
                        Image(systemName: "bolt.fill")
                        Text("ASSIMILATE")
                    }
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .foregroundColor(.black)
                    .background(state.isBusy || state.isRunning ? Color.green.opacity(0.3) : Color.green)
                    .cornerRadius(6)
                }
                .buttonStyle(.plain)
                .disabled(state.isBusy || state.isRunning)
                
                Button(action: { state.stopAll() }) {
                    HStack {
                        Image(systemName: "power")
                        Text("SEVER LINK")
                    }
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .foregroundColor(.black)
                    .background(state.isBusy || !state.isRunning ? Color.red.opacity(0.3) : Color.red.opacity(0.8))
                    .cornerRadius(6)
                }
                .buttonStyle(.plain)
                .disabled(state.isBusy || !state.isRunning)
            }
            
            if state.isBusy {
                ProgressView()
                    .scaleEffect(0.8)
                    .tint(.green)
            }
            
            Divider()
                .background(Color.green.opacity(0.3))
            
            Button(action: { NSApplication.shared.terminate(nil) }) {
                HStack {
                    Image(systemName: "xmark.circle")
                    Text("QUIT BORG CONTROL")
                }
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .foregroundColor(.green.opacity(0.6))
                .background(Color.green.opacity(0.1))
                .cornerRadius(4)
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                if hovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(width: 300)
        .background(Color.black)
    }
}

struct StatusRow: View {
    let label: String
    let status: String
    
    var statusColor: Color {
        switch status {
        case "online": return .green
        case "offline": return .red.opacity(0.7)
        default: return .yellow
        }
    }
    
    var body: some View {
        HStack {
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)
                .shadow(color: statusColor.opacity(0.8), radius: 4)
            Text(label)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.green.opacity(0.8))
            Spacer()
            Text(status.uppercased())
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(statusColor)
        }
    }
}

// MARK: - App Delegate (Menu Bar)
class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var popover: NSPopover!
    let state = BorgState()
    var refreshTimer: Timer?
    var eventMonitor: Any?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusItem.button {
            let iconPath = Bundle.main.resourcePath.map { $0 + "/BorgCube.png" } ?? ""
            if let img = NSImage(contentsOfFile: iconPath) {
                img.size = NSSize(width: 18, height: 18)
                img.isTemplate = false
                button.image = img
            } else {
                button.title = "◼"
            }
            button.action = #selector(togglePopover)
        }
        
        let contentView = BorgControlView(state: state)
        
        popover = NSPopover()
        popover.contentSize = NSSize(width: 300, height: 310)
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(rootView: contentView)
        
        // Check immediately
        state.checkStatus()
        
        // Refresh every 5 seconds
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in
            self.state.checkStatus()
        }
    }
    
    @objc func togglePopover() {
        if popover.isShown {
            closePopover()
        } else {
            if let button = statusItem.button {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                state.checkStatus()
                // Monitor for clicks outside
                eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                    self?.closePopover()
                }
            }
        }
    }
    
    func closePopover() {
        popover.performClose(nil)
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
}

// MARK: - Main

// Single instance check
let lockPath = NSTemporaryDirectory() + "BorgControl.lock"
let lockFD = open(lockPath, O_WRONLY | O_CREAT, 0o600)
if flock(lockFD, LOCK_EX | LOCK_NB) != 0 {
    NSLog("BorgControl is already running")
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
