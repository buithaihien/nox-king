import SwiftUI

extension Notification.Name {
    static let sandboxFilesDidImportExternal = Notification.Name("sandboxFilesDidImportExternal")
}

@main
struct SandboxFilesApp: App {
    var body: some Scene {
        WindowGroup {
            RootSandboxView()
        }
    }
}

private struct RootSandboxView: View {
    private let workspaceURL: URL = {
        let fm = FileManager.default
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let workspace = docs.appendingPathComponent("Workspace", isDirectory: true)
        if !fm.fileExists(atPath: workspace.path) {
            try? fm.createDirectory(at: workspace, withIntermediateDirectories: true)
        }
        return workspace
    }()

    var body: some View {
        rootNav
            .onOpenURL { url in
                importIncomingURL(url)
            }
    }

    @ViewBuilder
    private var rootNav: some View {
        if #available(iOS 16.0, *) {
            NavigationStack {
                SandboxFilesView(directoryURL: workspaceURL, isRoot: true)
            }
        } else {
            NavigationView {
                SandboxFilesView(directoryURL: workspaceURL, isRoot: true)
            }
            .navigationViewStyle(.stack)
        }
    }

    private func importIncomingURL(_ url: URL) {
        guard url.isFileURL else { return }
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let fm = FileManager.default
        let fileName = url.lastPathComponent
        let base = (fileName as NSString).deletingPathExtension
        let ext = (fileName as NSString).pathExtension
        var dest = workspaceURL.appendingPathComponent(fileName)
        var idx = 1
        while fm.fileExists(atPath: dest.path) {
            let numbered = ext.isEmpty ? "\(base) (\(idx))" : "\(base) (\(idx)).\(ext)"
            dest = workspaceURL.appendingPathComponent(numbered)
            idx += 1
        }
        if (try? fm.copyItem(at: url, to: dest)) != nil {
            NotificationCenter.default.post(name: .sandboxFilesDidImportExternal, object: nil)
        }
    }
}
