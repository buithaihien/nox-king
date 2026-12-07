import CommonCrypto
import CryptoKit
import Darwin
import SwiftUI
import UIKit

// ============================================================================
// NOX KING — Giao diện & Lõi kết nối Server đè 100% lên mã nguồn gốc 3105
// (Thay thế trực tiếp ThreeOneOSFive/ContentView.swift, giữ nguyên KernelExploit
//  + MobileHouseArrest + PatchPackageCodec + DevicePatchService của 3105)
// ============================================================================

struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NoxKingRootView()
            .environmentObject(appState)
    }
}

struct NoxServerPackage: Codable, Identifiable {
    let id: String
    let packageId: String?
    let name: String
    let version: String
    let kind: String?
    let category: String
    let modeKey: String
    let fileType: String?
    let fileTypeLabel: String?
    let targetAppName: String
    let description: String?
    let fileName: String
    let sha256: String
    let hasPassword: Bool?
    let downloadUrl: String
    let encryptedUrl: String?
}

struct NoxSupportChannel: Codable, Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let url: String
    let type: String
}

struct NoxGuideItem: Codable, Identifiable {
    let id: String
    let title: String
    let summary: String
    let steps: [String]
    let videoUrl: String
}

struct NoxServerConfig: Codable {
    let serverName: String
    let appVersion: String
    let mode1Label: String
    let mode2Label: String
    let categories: [String]
    let supportChannels: [NoxSupportChannel]
    let guides: [NoxGuideItem]
}

struct NoxManifestResponse: Codable {
    struct KeyInfo: Codable {
        let code: String
        let label: String
        let keyTier: String?
        let keyType: String?
        let keyTypeLabel: String?
        let appliedPatchIds: [String]
        let deviceName: String?
        let deviceSystem: String?
        let deviceId: String?
        let expiresAt: String?
    }
    let key: KeyInfo
    let clientToken: String?
    let vaultKey: String?
    let config: NoxServerConfig
    let patches: [NoxServerPackage]
}

struct NoxEncryptedVaultPayload: Codable {
    let algorithm: String
    let id: String
    let fileName: String
    let sha256: String
    let packagePassword: String?
    let iv: String
    let tag: String
    let ciphertext: String
}

enum NoxAntiTamper {
    private static var applied = false

    static func denyDebugger() {
        guard !applied else { return }
        applied = true
        typealias PtraceType = @convention(c) (CInt, pid_t, UnsafeMutableRawPointer?, CInt) -> CInt
        if let handle = dlopen(nil, RTLD_NOW) {
            if let sym = dlsym(handle, "ptrace") {
                let fn = unsafeBitCast(sym, to: PtraceType.self)
                _ = fn(31, 0, nil, 0) // PT_DENY_ATTACH
            }
            dlclose(handle)
        }
    }

    static func isDebuggerAttached() -> Bool {
        denyDebugger()
        return false
    }
}

/// Bộ giải mã .3105 đa phiên bản (hỗ trợ schema v1–v12+ của 3105 2.0 build8+ & gói ZIP manifest.json)
private enum NoxKing3105Decoder {
    private static let magic = Data("3105PATCH\0".utf8)
    private static let zipMagic = Data([0x50, 0x4B, 0x03, 0x04])

    private struct FlexEnvelope: Decodable {
        let schemaVersion: Int
        let keyAADVersion: Int?
        let packageID: UUID
        let isPasswordProtected: Bool
        let kdfSalt: Data?
        let kdfIterations: Int?
        let wrappedContentKey: Data?
        let publicContentKey: Data?
        let keyFingerprint: Data
        let encryptedPayload: Data
    }

    private struct FlexDirectory: Decodable {
        let id: UUID
        let bundleID: String
        let relativePath: String
    }

    private struct FlexRule: Decodable {
        let id: UUID
        let bundleID: String
        let relativePath: String
        let replacementFilename: String?
        let replacementData: Data?
    }

    private struct FlexProject: Decodable {
        let id: UUID
        let name: String
        let author: String?
        let isPrivate: Bool?
        let createdAt: Date?
        let updatedAt: Date?
        let bundleIdentifiers: [String]?
        let appGroupIdentifiers: [String]?
        let systemAppGroupIdentifiers: [String]?
        let directories: [FlexDirectory]?
        let rules: [FlexRule]?
    }

    private struct FlexPayload: Decodable {
        let project: FlexProject
    }

    static func decodeProject(_ data: Data, password: String?) throws -> PatchProject {
        if data.count >= 4, data.prefix(4) == zipMagic {
            return try decodeZipManifestPackage(data)
        }
        do {
            return try PatchPackageCodec.decode(data, password: password).project
        } catch {
            return try decodeFlexible(data, password: password)
        }
    }

    private static func decodeZipManifestPackage(_ data: Data) throws -> PatchProject {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("nk_zip_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let zipURL = tempDir.appendingPathComponent("pkg.zip")
        try data.write(to: zipURL, options: .atomic)
        let extractDir = tempDir.appendingPathComponent("out", isDirectory: true)
        try FileManager.default.createDirectory(at: extractDir, withIntermediateDirectories: true)
        _ = try ZIPArchiveExtractor.extract(archiveURL: zipURL, into: extractDir)

        let manifestURL = extractDir.appendingPathComponent("manifest.json")
        guard FileManager.default.fileExists(atPath: manifestURL.path),
              let manifestData = try? Data(contentsOf: manifestURL),
              let json = try? JSONSerialization.jsonObject(with: manifestData) as? [String: Any] else {
            throw NSError(domain: "NoxKing", code: 415, userInfo: [NSLocalizedDescriptionKey: "Gói NOX KING thiếu manifest.json hợp lệ."])
        }

        let name = (json["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Gói NOX KING"
        let bundles = (json["bundleIdentifiers"] as? [String]) ?? (json["bundleIds"] as? [String]) ?? []
        guard !bundles.isEmpty else {
            throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói NOX KING chưa khai báo Bundle ID ứng dụng đích."])
        }

        let ops = (json["operations"] as? [[String: Any]]) ?? []
        var rules: [PatchRule] = []
        var dirs: [PatchDirectory] = []
        var seenDirs = Set<String>()

        for op in ops {
            let srcRel = (op["source"] as? String) ?? ""
            let dstRaw = (op["destination"] as? String) ?? (op["target"] as? String) ?? ""
            let dstRel = dstRaw.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            guard !srcRel.isEmpty, !dstRel.isEmpty else { continue }
            let srcURL = extractDir.appendingPathComponent(srcRel)
            guard let payloadBytes = try? Data(contentsOf: srcURL) else { continue }
            let filename = (dstRel as NSString).lastPathComponent
            let parts = dstRel.split(separator: "/").map(String.init)
            for bundleID in bundles {
                if parts.count > 1 {
                    for i in 1..<parts.count {
                        let dRel = parts[0..<i].joined(separator: "/")
                        let key = "\(bundleID)\0\(dRel)"
                        if seenDirs.insert(key).inserted {
                            dirs.append(PatchDirectory(bundleID: bundleID, relativePath: dRel))
                        }
                    }
                }
                rules.append(PatchRule(
                    bundleID: bundleID,
                    relativePath: dstRel,
                    replacementFilename: filename,
                    replacementData: payloadBytes
                ))
            }
        }

        guard !rules.isEmpty else {
            throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói NOX KING không chứa tệp áp dụng hợp lệ."])
        }

        let stableSeed = Data(("noxking.zip." + ((json["packageID"] as? String) ?? (json["id"] as? String) ?? name)).utf8)
        let hash = Array(SHA256.hash(data: stableSeed))
        let uuidBytes: uuid_t = (hash[0], hash[1], hash[2], hash[3], hash[4], hash[5], (hash[6] & 0x0f) | 0x40, hash[7], (hash[8] & 0x3f) | 0x80, hash[9], hash[10], hash[11], hash[12], hash[13], hash[14], hash[15])
        return PatchProject(
            id: UUID(uuid: uuidBytes),
            name: name,
            author: "NOX KING",
            isPrivate: false,
            createdAt: Date(),
            updatedAt: Date(),
            bundleIdentifiers: bundles,
            directories: dirs,
            rules: rules
        )
    }

    private static func decodeFlexible(_ data: Data, password: String?) throws -> PatchProject {
        guard data.count > magic.count, data.prefix(magic.count) == magic else {
            throw NSError(domain: "NoxKing", code: 415, userInfo: [NSLocalizedDescriptionKey: "Tệp gói NOX KING không đúng định dạng."])
        }
        let env = try PropertyListDecoder().decode(FlexEnvelope.self, from: Data(data.dropFirst(magic.count)))
        let contentKey: Data
        if env.isPasswordProtected {
            guard let pw = password, !pw.isEmpty,
                  let salt = env.kdfSalt,
                  let iterations = env.kdfIterations,
                  let wrapped = env.wrappedContentKey else {
                throw NSError(domain: "NoxKing", code: 401, userInfo: [NSLocalizedDescriptionKey: "Gói NOX KING yêu cầu mật khẩu."])
            }
            let wrappingKey = try derivePBKDF2(password: pw, salt: salt, iterations: iterations)
            var keyVersions = [env.keyAADVersion ?? env.schemaVersion, env.schemaVersion]
            keyVersions.append(contentsOf: Array((1...12).reversed()))
            var triedKeyVers = Set<Int>()
            var openedKey: Data?
            for v in keyVersions where triedKeyVers.insert(v).inserted {
                let aad = Data("3105PATCH/v\(v)/key/\(env.packageID.uuidString)".utf8)
                if let k = try? openGCM(wrapped, key: wrappingKey, aad: aad) {
                    openedKey = k
                    break
                }
            }
            guard let k = openedKey else {
                throw NSError(domain: "NoxKing", code: 403, userInfo: [NSLocalizedDescriptionKey: "Sai mật khẩu hoặc không mở được khoá gói NOX KING."])
            }
            contentKey = k
        } else {
            guard let pub = env.publicContentKey, pub.count == 32 else {
                throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói NOX KING thiếu khoá xác thực."])
            }
            contentKey = pub
        }

        var payloadVersions = [env.schemaVersion]
        payloadVersions.append(contentsOf: Array((1...12).reversed()))
        var triedPayloadVers = Set<Int>()
        var plainPayload: Data?
        for v in payloadVersions where triedPayloadVers.insert(v).inserted {
            let aad = Data("3105PATCH/v\(v)/payload/\(env.packageID.uuidString)".utf8)
            if let p = try? openGCM(env.encryptedPayload, key: contentKey, aad: aad) {
                plainPayload = p
                break
            }
        }
        guard let plainPayload else {
            throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Không giải mã được nội dung gói NOX KING."])
        }

        let decoded = try PropertyListDecoder().decode(FlexPayload.self, from: plainPayload)
        let fp = decoded.project
        var seen = Set<String>()
        let allBundles = ((fp.bundleIdentifiers ?? []) + (fp.appGroupIdentifiers ?? []) + (fp.systemAppGroupIdentifiers ?? []))
            .filter { seen.insert($0).inserted }
        let dirs = (fp.directories ?? []).map { PatchDirectory(id: $0.id, bundleID: $0.bundleID, relativePath: $0.relativePath) }
        let rules = (fp.rules ?? []).map {
            PatchRule(
                id: $0.id,
                bundleID: $0.bundleID,
                relativePath: $0.relativePath,
                replacementFilename: ($0.replacementFilename ?? "").isEmpty ? ($0.relativePath as NSString).lastPathComponent : ($0.replacementFilename ?? ""),
                replacementData: $0.replacementData ?? Data()
            )
        }
        return PatchProject(
            id: fp.id,
            name: fp.name.trimmingCharacters(in: .whitespacesAndNewlines),
            author: (fp.author ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
            isPrivate: fp.isPrivate ?? false,
            createdAt: fp.createdAt ?? Date(),
            updatedAt: fp.updatedAt ?? Date(),
            bundleIdentifiers: allBundles,
            directories: dirs,
            rules: rules
        )
    }

    private static func openGCM(_ combined: Data, key: Data, aad: Data) throws -> Data {
        let box = try AES.GCM.SealedBox(combined: combined)
        return try AES.GCM.open(box, using: SymmetricKey(data: key), authenticating: aad)
    }

    private static func derivePBKDF2(password: String, salt: Data, iterations: Int) throws -> Data {
        let pwData = Data(password.utf8)
        var out = Data(count: 32)
        let status = out.withUnsafeMutableBytes { outBuf in
            pwData.withUnsafeBytes { pwBuf in
                salt.withUnsafeBytes { saltBuf in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        pwBuf.bindMemory(to: Int8.self).baseAddress,
                        pwData.count,
                        saltBuf.bindMemory(to: UInt8.self).baseAddress,
                        salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        UInt32(iterations),
                        outBuf.bindMemory(to: UInt8.self).baseAddress,
                        32
                    )
                }
            }
        }
        guard status == kCCSuccess else {
            throw NSError(domain: "NoxKing", code: 500, userInfo: [NSLocalizedDescriptionKey: "Lỗi giải mã gói NOX KING."])
        }
        return out
    }
}

/// Cầu nối trực tiếp sang lõi giải mã .3105 & MobileHouseArrest có sẵn của YangJiiii/3105
enum NoxKingPatchBridge {
    private static let projectMapKey = "noxking.projectMap"

    private static func loadProjectMap() -> [String: String] {
        UserDefaults.standard.dictionary(forKey: projectMapKey) as? [String: String] ?? [:]
    }

    private static func saveProjectID(_ uuid: UUID, for packageID: String) {
        var map = loadProjectMap()
        map[packageID] = uuid.uuidString
        UserDefaults.standard.set(map, forKey: projectMapKey)
    }

    static func hasLocalReceipt(packageID: String) -> Bool {
        guard let raw = loadProjectMap()[packageID], let uuid = UUID(uuidString: raw) else {
            return false
        }
        return DevicePatchService.latestReceipt(projectID: uuid) != nil
    }

    static func applyPackage(packageID: String, data: Data, password: String? = nil) async throws {
        try await Task.detached(priority: .userInitiated) {
            let project = try NoxKing3105Decoder.decodeProject(data, password: password)
            saveProjectID(project.id, for: packageID)
            if let existing = DevicePatchService.latestReceipt(projectID: project.id) {
                do {
                    try DevicePatchService.resetToAppliedState(receipt: existing, project: project)
                } catch {
                    try? DevicePatchService.restore(receipt: existing, allowChangedTargets: true)
                    _ = try DevicePatchService.apply(project: project)
                }
            } else {
                _ = try DevicePatchService.apply(project: project)
            }
        }.value
    }

    static func restorePackage(packageID: String, data: Data?, password: String? = nil) async throws {
        try await Task.detached(priority: .userInitiated) {
            var targetProjectID: UUID?
            let map = loadProjectMap()
            if let raw = map[packageID], let parsed = UUID(uuidString: raw) {
                targetProjectID = parsed
            } else if let data {
                let project = try NoxKing3105Decoder.decodeProject(data, password: password)
                targetProjectID = project.id
            }
            guard let projectID = targetProjectID,
                  let receipt = DevicePatchService.latestReceipt(projectID: projectID) else {
                return
            }
            try DevicePatchService.restore(receipt: receipt, allowChangedTargets: true)
        }.value
    }
}

enum NoxToastKind: Equatable {
    case loading, enabled, disabled, error
}

struct NoxToastItem: Equatable {
    let id = UUID()
    let kind: NoxToastKind
    let title: String
    let message: String
}

@MainActor
final class NoxKingEngine: ObservableObject {
    static let defaultServerBaseURL = "https://biohub.scaninfo.vn"
    static let showServerLinkButton: Bool = false
    @Published var topToast: NoxToastItem?
    private var toastDismissTask: Task<Void, Never>?

    func showTopToast(kind: NoxToastKind, title: String, message: String, autoDismiss: Double? = 3.2) {
        toastDismissTask?.cancel()
        let item = NoxToastItem(kind: kind, title: title, message: message)
        withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
            topToast = item
        }
        if let delay = autoDismiss {
            toastDismissTask = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                guard !Task.isCancelled, self?.topToast?.id == item.id else { return }
                withAnimation(.easeInOut(duration: 0.22)) {
                    self?.topToast = nil
                }
            }
        }
    }

    func dismissTopToast() {
        toastDismissTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) {
            topToast = nil
        }
    }

    @Published var serverBaseURL: String = {
        let saved = UserDefaults.standard.string(forKey: "noxking.serverUrl")?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let saved, !saved.isEmpty {
            return saved
        }
        return "https://biohub.scaninfo.vn"
    }()
    @Published var licenseKey: String = UserDefaults.standard.string(forKey: "noxking.key") ?? ""
    @Published var manifest: NoxManifestResponse?
    @Published var appliedIDs: Set<String> = []
    @Published var busyID: String?
    @Published var isLoading = false
    @Published var statusText: String = ""

    func updateServerURL(_ raw: String) {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while cleaned.hasSuffix("/") { cleaned.removeLast() }
        if !cleaned.isEmpty && !cleaned.hasPrefix("http://") && !cleaned.hasPrefix("https://") {
            cleaned = "https://" + cleaned
        }
        let next = cleaned.isEmpty ? Self.defaultServerBaseURL : cleaned
        serverBaseURL = next
        UserDefaults.standard.set(next, forKey: "noxking.serverUrl")
    }

    var hardwareDeviceID: String {
        UIDevice.current.identifierForVendor?.uuidString ?? "NOX-IOS-DEVICE"
    }

    private var cacheFolder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("NoxKingVault", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func activateKey(_ rawKey: String) async {
        guard !NoxAntiTamper.isDebuggerAttached() else {
            statusText = "Phát hiện trình gỡ lỗi — đã khoá thực thi."
            return
        }
        let trimmed = rawKey.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !trimmed.isEmpty else {
            statusText = "Vui lòng nhập Key kích hoạt."
            return
        }
        guard let url = URL(string: "\(serverBaseURL)/api/client/activate") else {
            statusText = "Địa chỉ máy chủ không hợp lệ."
            return
        }

        isLoading = true
        statusText = ""
        defer { isLoading = false }

        do {
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 20
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            let body: [String: String] = [
                "key": trimmed,
                "deviceName": AppInfo.hardwareDisplayName,
                "deviceSystem": "iOS \(AppInfo.osVersion)",
                "deviceId": hardwareDeviceID
            ]
            req.httpBody = try JSONEncoder().encode(body)

            let (data, response) = try await URLSession.shared.data(for: req)
            let http = response as? HTTPURLResponse
            let statusCode = http?.statusCode ?? 0
            let contentType = http?.value(forHTTPHeaderField: "Content-Type")?.lowercased() ?? ""
            let previewText = String(data: data.prefix(200), encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

            if contentType.contains("text/html") || previewText.hasPrefix("<") {
                if statusCode == 404 {
                    statusText = "Máy chủ chưa được công khai (404). Hãy bấm Share/Deploy ứng dụng trên AI Studio hoặc đổi sang tên miền hosting của bạn."
                } else {
                    statusText = "Không thể kết nối tới máy chủ. Vui lòng thử lại sau."
                }
                return
            }

            guard (200...299).contains(statusCode) else {
                if let msgObj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let msg = msgObj["error"] as? String, !msg.isEmpty {
                    statusText = msg
                } else {
                    statusText = "Key không hợp lệ, đã hết hạn hoặc đang khoá ở máy khác (HTTP \(statusCode))."
                }
                return
            }

            let decoded = try JSONDecoder().decode(NoxManifestResponse.self, from: data)
            self.licenseKey = decoded.key.code
            self.manifest = decoded
            self.appliedIDs = Set(decoded.key.appliedPatchIds)
            UserDefaults.standard.set(decoded.key.code, forKey: "noxking.key")
        } catch {
            statusText = "Lỗi kết nối máy chủ: \(error.localizedDescription)"
        }
    }

    func logoutKey() {
        UserDefaults.standard.removeObject(forKey: "noxking.key")
        licenseKey = ""
        manifest = nil
        appliedIDs = []
        statusText = ""
    }

    @Published var statusIsError = false
    @Published var passwordPromptPackage: NoxServerPackage?

    private func ensureExploitReady(appState: AppState) async {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        let applicable = KernelExploit.isApplicable(
            major: v.majorVersion,
            minor: v.minorVersion,
            patch: v.patchVersion,
            build: AppInfo.osBuild
        )
        guard applicable else { return }

        if !appState.exploitStatus.isSuccess && !appState.exploitStatus.isFailed && !appState.kernelExploitRunning {
            appState.runKernelExploitIfNeeded()
        }

        if appState.kernelExploitRunning {
            statusIsError = false
            statusText = "Đang khởi chạy lõi NOX KING (chờ 10–30 giây)..."
            let deadline = Date().addingTimeInterval(45)
            while appState.kernelExploitRunning && Date() < deadline {
                try? await Task.sleep(nanoseconds: 350_000_000)
            }
        }
    }

    private func formatApplyError(_ error: Error, pkgName: String) -> String {
        if let patchErr = error as? PatchPackageError {
            switch patchErr {
            case .targetAppUnavailable(let bundleID):
                return "Không truy cập được ứng dụng đích (\(bundleID)). Hãy kiểm tra ứng dụng đã cài trên máy và NOX KING được ký đúng Bundle ID com.apple.mobile.MobileHouseArrest."
            case .targetOccupied(let target):
                return "Tệp đích đang được gói khác áp dụng (\(target)). Hãy tắt gói trùng trước rồi thử lại."
            case .applyFailed:
                return "Không ghi được tệp cho \(pkgName). Hãy tắt hoàn toàn app/game đích khỏi đa nhiệm, kiểm tra trạng thái Lõi NOX KING rồi thử lại."
            case .unsafeTargetPath:
                return "Đường dẫn đích trong gói \(pkgName) không hợp lệ hoặc container chưa được hỗ trợ."
            case .invalidPasswordOrCorruptedPackage:
                return "Sai mật khẩu hoặc tệp \(pkgName) bị lỗi cấu trúc gói NOX KING."
            default:
                return "Lỗi NOX KING (\(pkgName)): \(patchErr.localizedDescription)"
            }
        }
        return "Lỗi thực thi \(pkgName): \(error.localizedDescription)"
    }

    func togglePackage(_ pkg: NoxServerPackage, password: String? = nil, forceApply: Bool = false, appState: AppState) async {
        guard !NoxAntiTamper.isDebuggerAttached() else {
            statusIsError = true
            statusText = "Phát hiện can thiệp bộ nhớ — từ chối thực thi."
            return
        }
        guard var currentManifest = manifest else { return }

        let enable = forceApply ? true : !appliedIDs.contains(pkg.id)
        busyID = pkg.id
        statusIsError = false
        statusText = ""
        showTopToast(
            kind: .loading,
            title: enable ? "Đang bật chức năng" : "Đang tắt chức năng",
            message: pkg.name,
            autoDismiss: nil
        )
        defer { busyID = nil }

        await ensureExploitReady(appState: appState)

        do {
            if enable {
                let fetched = try await fetchAndDecryptPackageWithRefresh(pkg, manifest: &currentManifest)
                let effectivePassword = (password?.isEmpty == false) ? password : fetched.packagePassword
                try await NoxKingPatchBridge.applyPackage(packageID: pkg.id, data: fetched.data, password: effectivePassword)
                appliedIDs.insert(pkg.id)
                statusIsError = false
                showTopToast(kind: .enabled, title: "Đã bật thành công", message: pkg.name, autoDismiss: 3.0)
            } else {
                let cached = try? await fetchAndDecryptPackageWithRefresh(pkg, manifest: &currentManifest)
                let effectivePassword = (password?.isEmpty == false) ? password : cached?.packagePassword
                try await NoxKingPatchBridge.restorePackage(packageID: pkg.id, data: cached?.data, password: effectivePassword)
                appliedIDs.remove(pkg.id)
                statusIsError = false
                showTopToast(kind: .disabled, title: "Đã tắt & khôi phục gốc", message: pkg.name, autoDismiss: 3.0)
            }
            try? await syncPackageToggle(manifest: currentManifest, patchId: pkg.id, applied: enable)
        } catch let nsErr as NSError where nsErr.domain == "NoxKing" && nsErr.code == 401 {
            statusIsError = true
            let msg = "Gói \(pkg.name) có mật khẩu — vui lòng nhập để mở."
            showTopToast(kind: .error, title: "Yêu cầu mật khẩu", message: msg, autoDismiss: 3.5)
            passwordPromptPackage = pkg
        } catch {
            statusIsError = true
            let msg = formatApplyError(error, pkgName: pkg.name)
            showTopToast(kind: .error, title: "Thao tác thất bại", message: msg, autoDismiss: 4.5)
        }
    }

    private func fetchAndDecryptPackageWithRefresh(
        _ pkg: NoxServerPackage,
        manifest: inout NoxManifestResponse
    ) async throws -> (data: Data, packagePassword: String?) {
        do {
            return try await fetchAndDecryptPackage(pkg, manifest: manifest)
        } catch let err as NSError where err.code == 401 || err.code == 403 {
            await activateKey(manifest.key.code)
            if let refreshed = self.manifest {
                manifest = refreshed
                return try await fetchAndDecryptPackage(pkg, manifest: refreshed)
            }
            throw err
        }
    }

    private func fetchAndDecryptPackage(
        _ pkg: NoxServerPackage,
        manifest: NoxManifestResponse
    ) async throws -> (data: Data, packagePassword: String?) {
        let dest = cacheFolder.appendingPathComponent("\(pkg.id)_\(pkg.fileName)")
        if pkg.hasPassword != true,
           FileManager.default.fileExists(atPath: dest.path),
           let cached = try? Data(contentsOf: dest) {
            if pkg.sha256.isEmpty || (try? verifySha256(cached, expected: pkg.sha256, fileName: pkg.fileName)) != nil {
                return (cached, nil)
            }
        }

        if let token = manifest.clientToken,
           let hexKey = manifest.vaultKey,
           let vaultURL = URL(string: "\(serverBaseURL)/api/client/vault/\(pkg.id)") ?? pkg.encryptedUrl.flatMap(URL.init(string:)) {
            var req = URLRequest(url: vaultURL)
            req.timeoutInterval = 30
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            let (encData, response) = try await URLSession.shared.data(for: req)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if !(200...299).contains(code) {
                let serverMsg = (try? JSONSerialization.jsonObject(with: encData) as? [String: Any])?["error"] as? String
                throw NSError(domain: "NoxKing", code: code, userInfo: [
                    NSLocalizedDescriptionKey: serverMsg ?? "Máy chủ từ chối tải vault (HTTP \(code))"
                ])
            }
            let payload = try JSONDecoder().decode(NoxEncryptedVaultPayload.self, from: encData)

            let symKey = SymmetricKey(data: Data(hexString: hexKey))
            guard let ivData = Data(base64Encoded: payload.iv),
                  let cipherData = Data(base64Encoded: payload.ciphertext),
                  let tagData = Data(base64Encoded: payload.tag) else {
                throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói mã hoá AES-GCM bị hỏng."])
            }
            let nonce = try AES.GCM.Nonce(data: ivData)
            let sealedBox = try AES.GCM.SealedBox(nonce: nonce, ciphertext: cipherData, tag: tagData)
            let decrypted = try AES.GCM.open(sealedBox, using: symKey)
            try verifySha256(decrypted, expected: payload.sha256, fileName: payload.fileName)
            try? decrypted.write(to: dest, options: .atomic)
            return (decrypted, payload.packagePassword)
        }

        guard let remoteURL = URL(string: pkg.downloadUrl) else {
            throw NSError(domain: "NoxKing", code: 400, userInfo: [NSLocalizedDescriptionKey: "URL tải gói không hợp lệ."])
        }
        let (data, response) = try await URLSession.shared.data(from: remoteURL)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw NSError(domain: "NoxKing", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Không tải được tệp từ máy chủ (HTTP \(http.statusCode))."])
        }
        try verifySha256(data, expected: pkg.sha256, fileName: pkg.fileName)
        try? data.write(to: dest, options: .atomic)
        return (data, nil)
    }

    private func verifySha256(_ data: Data, expected: String, fileName: String) throws {
        guard !expected.isEmpty else { return }
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        if digest.lowercased() != expected.lowercased() {
            throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Sai chữ ký SHA-256 cho \(fileName)"])
        }
    }

    private func syncPackageToggle(manifest: NoxManifestResponse, patchId: String, applied: Bool) async throws {
        guard let url = URL(string: "\(serverBaseURL)/api/client/package-toggle") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token = manifest.clientToken {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: [
            "key": manifest.key.code,
            "patchId": patchId,
            "applied": applied,
            "deviceId": hardwareDeviceID
        ])
        _ = try await URLSession.shared.data(for: req)
    }
}

private enum NoxTheme {
    static let bgTop = Color(red: 0.020, green: 0.026, blue: 0.043)
    static let bgBottom = Color(red: 0.042, green: 0.055, blue: 0.088)
    static let card = Color(red: 0.062, green: 0.082, blue: 0.125)
    static let cardElevated = Color(red: 0.090, green: 0.118, blue: 0.178)
    static let cardDeep = Color(red: 0.038, green: 0.050, blue: 0.078)
    static let gold = Color(red: 0.945, green: 0.745, blue: 0.295)
    static let goldBright = Color(red: 0.995, green: 0.855, blue: 0.480)
    static let goldDeep = Color(red: 0.780, green: 0.560, blue: 0.160)
    static let goldSoft = Color(red: 0.945, green: 0.745, blue: 0.295).opacity(0.15)
    static let border = Color.white.opacity(0.085)
    static let borderGold = Color(red: 0.945, green: 0.745, blue: 0.295).opacity(0.42)
    static let textPrimary = Color(red: 0.960, green: 0.972, blue: 0.992)
    static let textMuted = Color(red: 0.560, green: 0.620, blue: 0.715)
    static let emerald = Color(red: 0.230, green: 0.870, blue: 0.590)
    static let sky = Color(red: 0.300, green: 0.760, blue: 0.990)
    static let rose = Color(red: 0.960, green: 0.380, blue: 0.450)
    static let danger = Color(red: 0.955, green: 0.355, blue: 0.415)

    static var goldGradient: LinearGradient {
        LinearGradient(colors: [goldBright, gold, goldDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var canvasGradient: LinearGradient {
        LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)
    }

    static func cardBorder(active: Bool = false) -> LinearGradient {
        LinearGradient(
            colors: active
                ? [goldBright.opacity(0.65), gold.opacity(0.25), Color.white.opacity(0.05)]
                : [Color.white.opacity(0.15), Color.white.opacity(0.04)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func typeColor(_ code: String?) -> Color {
        switch (code ?? "vip").lowercased() {
        case "tu_chien": return rose
        case "sinh_ton": return emerald
        case "phong": return sky
        default: return gold
        }
    }

    static func typeLabel(_ code: String?, fallback: String? = nil) -> String {
        if let f = fallback, !f.isEmpty { return f }
        switch (code ?? "vip").lowercased() {
        case "tu_chien": return "Bắn Tử Chiến"
        case "sinh_ton": return "Bắn Sinh Tồn"
        case "phong": return "Bắn Phòng"
        default: return "VIP"
        }
    }

    static func typeIcon(_ code: String?) -> String {
        switch (code ?? "vip").lowercased() {
        case "tu_chien": return "flame.fill"
        case "sinh_ton": return "scope"
        case "phong": return "shield.fill"
        default: return "crown.fill"
        }
    }
}

private func noxMaskedURL(_ raw: String) -> String {
    let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !clean.isEmpty else { return "Chưa cấu hình" }
    if clean.hasPrefix("https://") { return "https://••••••••••••" }
    if clean.hasPrefix("http://") { return "http://••••••••••••" }
    return "••••••••••••"
}

private struct NoxTopToastBanner: View {
    let toast: NoxToastItem
    let onDismiss: () -> Void

    private var accentColor: Color {
        switch toast.kind {
        case .loading: return NoxTheme.gold
        case .enabled: return NoxTheme.emerald
        case .disabled: return NoxTheme.gold
        case .error: return NoxTheme.danger
        }
    }

    private var iconName: String {
        switch toast.kind {
        case .loading: return "bolt.fill"
        case .enabled: return "checkmark.circle.fill"
        case .disabled: return "power.circle.fill"
        case .error: return "exclamationmark.triangle.fill"
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(accentColor.opacity(0.18))
                    .frame(width: 36, height: 36)
                if toast.kind == .loading {
                    ProgressView()
                        .tint(accentColor)
                        .scaleEffect(0.85)
                } else {
                    Image(systemName: iconName)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(accentColor)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(toast.title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(accentColor)
                Text(toast.message)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(NoxTheme.textPrimary)
                    .lineLimit(2)
            }

            Spacer(minLength: 4)

            if toast.kind != .loading {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(NoxTheme.textMuted)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(NoxTheme.cardElevated.opacity(0.96))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(accentColor.opacity(0.50), lineWidth: 1.1)
        )
        .shadow(color: Color.black.opacity(0.55), radius: 18, y: 8)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .onTapGesture {
            if toast.kind != .loading { onDismiss() }
        }
    }
}

private struct NoxServerSheet: View {
    @ObservedObject var engine: NoxKingEngine
    @Environment(\.dismiss) private var dismiss
    @State private var draftURL: String
    @State private var revealURL = false

    init(engine: NoxKingEngine) {
        self.engine = engine
        _draftURL = State(initialValue: engine.serverBaseURL)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NoxTheme.canvasGradient.ignoresSafeArea()
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("LINK MÁY CHỦ KẾT NỐI")
                            .font(.caption.weight(.bold))
                            .tracking(1.3)
                            .foregroundStyle(NoxTheme.gold)
                        Text("Địa chỉ mặc định được ẩn để bảo vệ máy chủ. Bấm biểu tượng mắt để xem hoặc chỉnh sửa.")
                            .font(.footnote)
                            .foregroundStyle(NoxTheme.textMuted)
                    }

                    HStack(spacing: 10) {
                        Group {
                            if revealURL {
                                TextField("https://ten-mien-cua-ban", text: $draftURL)
                            } else {
                                SecureField("https://ten-mien-cua-ban", text: $draftURL)
                            }
                        }
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.callout.monospaced())
                        .foregroundStyle(NoxTheme.textPrimary)

                        Button { revealURL.toggle() } label: {
                            Image(systemName: revealURL ? "eye.slash.fill" : "eye.fill")
                                .font(.callout)
                                .foregroundStyle(NoxTheme.gold)
                                .frame(width: 36, height: 36)
                                .background(NoxTheme.goldSoft, in: RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    .padding(12)
                    .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(NoxTheme.borderGold, lineWidth: 1))

                    HStack(spacing: 12) {
                        Button {
                            draftURL = NoxKingEngine.defaultServerBaseURL
                            engine.updateServerURL(NoxKingEngine.defaultServerBaseURL)
                            dismiss()
                        } label: {
                            Text("Mặc định")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(NoxTheme.cardElevated, in: RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(NoxTheme.border, lineWidth: 1))
                                .foregroundStyle(NoxTheme.textPrimary)
                        }

                        Button {
                            engine.updateServerURL(draftURL)
                            dismiss()
                        } label: {
                            Text("Lưu máy chủ")
                                .font(.subheadline.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(NoxTheme.goldGradient, in: RoundedRectangle(cornerRadius: 14))
                                .foregroundStyle(.black)
                        }
                    }

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Cài đặt máy chủ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                        .foregroundStyle(NoxTheme.textMuted)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium])
    }
}

struct NoxKingRootView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var engine = NoxKingEngine()

    init() {
        let ud = UserDefaults.standard
        if ud.string(forKey: "settings.language") == nil { ud.set("vi", forKey: "settings.language") }
        if ud.string(forKey: "language") == nil { ud.set("vi", forKey: "language") }
    }
    @State private var inputKey = ""
    @State private var showServerSheet = false
    @State private var secretTapCount = 0

    var body: some View {
        Group {
            if let manifest = engine.manifest {
                TabView {
                    NoxFeaturesTab(engine: engine, manifest: manifest, appState: appState)
                        .tabItem { Label("Chức năng", systemImage: "gamecontroller.fill") }

                    NoxGuidesTab(guides: manifest.config.guides)
                        .tabItem { Label("Hướng dẫn", systemImage: "play.rectangle.fill") }

                    NoxProfileTab(engine: engine, manifest: manifest, appState: appState)
                        .tabItem { Label("Hồ sơ", systemImage: "person.crop.circle.fill") }
                }
                .tint(NoxTheme.gold)
                .overlay(alignment: .top) {
                    if let toast = engine.topToast {
                        NoxTopToastBanner(toast: toast) { engine.dismissTopToast() }
                            .transition(.move(edge: .top).combined(with: .opacity))
                            .zIndex(999)
                    }
                }
                .animation(.spring(response: 0.32, dampingFraction: 0.84), value: engine.topToast)
            } else {
                NavigationStack {
                    ZStack {
                        NoxTheme.canvasGradient.ignoresSafeArea()

                        RadialGradient(
                            colors: [NoxTheme.gold.opacity(0.22), Color.clear],
                            center: .top,
                            startRadius: 10,
                            endRadius: 360
                        )
                        .ignoresSafeArea()

                        RadialGradient(
                            colors: [NoxTheme.sky.opacity(0.08), Color.clear],
                            center: .bottomTrailing,
                            startRadius: 20,
                            endRadius: 300
                        )
                        .ignoresSafeArea()

                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 24) {
                                Spacer(minLength: 32)

                                VStack(spacing: 14) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 28)
                                            .fill(NoxTheme.gold.opacity(0.12))
                                            .frame(width: 104, height: 104)
                                            .blur(radius: 10)

                                        RoundedRectangle(cornerRadius: 26)
                                            .fill(
                                                LinearGradient(
                                                    colors: [NoxTheme.cardElevated, NoxTheme.cardDeep],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                            .frame(width: 90, height: 90)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 26)
                                                    .stroke(NoxTheme.cardBorder(active: true), lineWidth: 1.5)
                                            )
                                            .shadow(color: NoxTheme.gold.opacity(0.28), radius: 20, y: 8)

                                        Image(systemName: "crown.fill")
                                            .font(.system(size: 40))
                                            .foregroundStyle(NoxTheme.goldGradient)
                                    }
                                    .onTapGesture {
                                        secretTapCount += 1
                                        if secretTapCount >= 5 {
                                            secretTapCount = 0
                                            showServerSheet = true
                                        }
                                    }

                                    VStack(spacing: 6) {
                                        Text("EXCLUSIVE LUXURY EDITION")
                                            .font(.caption2.weight(.bold))
                                            .tracking(2.6)
                                            .foregroundStyle(NoxTheme.gold)

                                        Text("NOX KING")
                                            .font(.system(size: 34, weight: .black, design: .rounded))
                                            .tracking(2.0)
                                            .foregroundStyle(NoxTheme.textPrimary)

                                        Text("Kích hoạt Key độc quyền · Khoá 1 thiết bị")
                                            .font(.footnote)
                                            .foregroundStyle(NoxTheme.textMuted)
                                    }
                                }

                                VStack(alignment: .leading, spacing: 16) {
                                    HStack {
                                        Text("KEY KÍCH HOẠT")
                                            .font(.caption2.weight(.bold))
                                            .tracking(1.4)
                                            .foregroundStyle(NoxTheme.gold)
                                        Spacer()
                                        Text("VIP & THƯỜNG")
                                            .font(.caption2.weight(.semibold))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(NoxTheme.goldSoft, in: Capsule())
                                            .foregroundStyle(NoxTheme.gold)
                                    }

                                    HStack(spacing: 10) {
                                        Image(systemName: "key.fill")
                                            .foregroundStyle(NoxTheme.gold)
                                        TextField("NXK-XXXX-XXXX-XXXX", text: $inputKey)
                                            .textInputAutocapitalization(.characters)
                                            .autocorrectionDisabled()
                                            .font(.callout.monospaced().weight(.semibold))
                                            .foregroundStyle(NoxTheme.textPrimary)

                                        if !inputKey.isEmpty {
                                            Button { inputKey = "" } label: {
                                                Image(systemName: "xmark.circle.fill")
                                                    .foregroundStyle(NoxTheme.textMuted)
                                            }
                                        } else {
                                            Button {
                                                if let clip = UIPasteboard.general.string {
                                                    inputKey = clip.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                                                }
                                            } label: {
                                                Text("Dán")
                                                    .font(.caption.weight(.bold))
                                                    .padding(.horizontal, 11)
                                                    .padding(.vertical, 5)
                                                    .background(NoxTheme.goldSoft, in: Capsule())
                                                    .foregroundStyle(NoxTheme.gold)
                                            }
                                        }
                                    }
                                    .padding(14)
                                    .background(NoxTheme.cardDeep, in: RoundedRectangle(cornerRadius: 15))
                                    .overlay(RoundedRectangle(cornerRadius: 15).stroke(NoxTheme.border, lineWidth: 1))

                                    if !engine.statusText.isEmpty {
                                        HStack(alignment: .top, spacing: 8) {
                                            Image(systemName: "exclamationmark.triangle.fill")
                                                .foregroundStyle(NoxTheme.danger)
                                                .font(.footnote)
                                            Text(engine.statusText)
                                                .font(.footnote)
                                                .foregroundStyle(NoxTheme.danger)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        .padding(12)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(NoxTheme.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(NoxTheme.danger.opacity(0.35), lineWidth: 1))
                                    }

                                    Button {
                                        Task { await engine.activateKey(inputKey) }
                                    } label: {
                                        HStack(spacing: 8) {
                                            if engine.isLoading {
                                                ProgressView().tint(.black)
                                            } else {
                                                Image(systemName: "sparkles")
                                                    .font(.subheadline.weight(.bold))
                                            }
                                            Text(engine.isLoading ? "Đang xác thực..." : "Kích hoạt ngay")
                                                .font(.body.weight(.bold))
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 15)
                                        .background(NoxTheme.goldGradient, in: RoundedRectangle(cornerRadius: 16))
                                        .foregroundStyle(.black)
                                        .shadow(color: NoxTheme.gold.opacity(0.32), radius: 14, y: 6)
                                    }
                                    .disabled(engine.isLoading)
                                    .opacity(engine.isLoading ? 0.7 : 1)

                                    Divider().background(NoxTheme.border)

                                    HStack {
                                        Label("\(AppInfo.hardwareDisplayName) · iOS \(AppInfo.osVersion)", systemImage: "iphone")
                                            .font(.caption2)
                                            .foregroundStyle(NoxTheme.textMuted)
                                            .lineLimit(1)
                                        Spacer()
                                        Label("NOX KING", systemImage: "checkmark.shield.fill")
                                            .font(.caption2.weight(.bold))
                                            .foregroundStyle(NoxTheme.emerald)
                                    }
                                }
                                .padding(22)
                                .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 24))
                                .overlay(RoundedRectangle(cornerRadius: 24).stroke(NoxTheme.cardBorder(active: true), lineWidth: 1))
                                .shadow(color: Color.black.opacity(0.45), radius: 22, y: 12)

                                if NoxKingEngine.showServerLinkButton {
                                    Button { showServerSheet = true } label: {
                                        Label("Cài đặt link máy chủ", systemImage: "server.rack")
                                            .font(.caption.weight(.medium))
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 8)
                                            .background(NoxTheme.card, in: Capsule())
                                            .overlay(Capsule().stroke(NoxTheme.border, lineWidth: 1))
                                            .foregroundStyle(NoxTheme.textMuted)
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 32)
                        }
                    }
                    .sheet(isPresented: $showServerSheet) {
                        NoxServerSheet(engine: engine)
                    }
                    .task {
                        if !engine.licenseKey.isEmpty {
                            await engine.activateKey(engine.licenseKey)
                        }
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

private struct NoxFeaturesTab: View {
    @ObservedObject var engine: NoxKingEngine
    let manifest: NoxManifestResponse
    @ObservedObject var appState: AppState

    @State private var selectedMode = "mode1"
    @State private var selectedFileType = "ALL"
    @State private var selectedCategory = "ALL"
    @State private var statusFilter = "all"
    @State private var searchText = ""
    @State private var passwordPromptPkg: NoxServerPackage?
    @State private var packagePassword = ""

    private var isVipKey: Bool {
        (manifest.key.keyType ?? "vip").lowercased() == "vip" || (manifest.key.keyTier ?? "").lowercased() == "vip"
    }

    private var availableFileTypes: [String] {
        let order = ["tu_chien", "sinh_ton", "phong", "vip"]
        let present = Set(manifest.patches.map { ($0.fileType ?? "vip").lowercased() })
        return order.filter { present.contains($0) }
    }

    var filtered: [NoxServerPackage] {
        manifest.patches.filter { pkg in
            let isOn = engine.appliedIDs.contains(pkg.id)
            let matchesStatus =
                statusFilter == "all" ||
                (statusFilter == "on" && isOn) ||
                (statusFilter == "off" && !isOn)
            let ft = (pkg.fileType ?? "vip").lowercased()
            let matchesFileType = selectedFileType == "ALL" || ft == selectedFileType
            return pkg.modeKey == selectedMode &&
                matchesStatus &&
                matchesFileType &&
                (selectedCategory == "ALL" || pkg.category == selectedCategory) &&
                (searchText.isEmpty || pkg.name.localizedCaseInsensitiveContains(searchText) || pkg.targetAppName.localizedCaseInsensitiveContains(searchText))
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NoxTheme.canvasGradient.ignoresSafeArea()

                RadialGradient(
                    colors: [NoxTheme.gold.opacity(0.12), Color.clear],
                    center: .top,
                    startRadius: 0,
                    endRadius: 280
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 14) {
                        // Luxury Hero Status Card
                        VStack(spacing: 12) {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(NoxTheme.goldSoft)
                                        .frame(width: 44, height: 44)
                                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(NoxTheme.borderGold, lineWidth: 1))
                                    Image(systemName: NoxTheme.typeIcon(manifest.key.keyType))
                                        .font(.title3)
                                        .foregroundStyle(NoxTheme.typeColor(manifest.key.keyType))
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text("Lõi NOX KING")
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(NoxTheme.textPrimary)
                                        Text(NoxTheme.typeLabel(manifest.key.keyType, fallback: manifest.key.keyTypeLabel))
                                            .font(.caption2.weight(.bold))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 2.5)
                                            .background(NoxTheme.typeColor(manifest.key.keyType).opacity(0.18), in: Capsule())
                                            .foregroundStyle(NoxTheme.typeColor(manifest.key.keyType))
                                    }
                                    Text(appState.exploitStatus.isSuccess ? "Hệ thống đã sẵn sàng · Đang bật \(engine.appliedIDs.count)/\(manifest.patches.count)" : "Sẵn sàng thực thi · \(manifest.patches.count) chức năng")
                                        .font(.caption)
                                        .foregroundStyle(appState.exploitStatus.isSuccess ? NoxTheme.emerald : NoxTheme.textMuted)
                                        .lineLimit(1)
                                }

                                Spacer()

                                if appState.kernelExploitRunning {
                                    ProgressView().tint(NoxTheme.gold)
                                } else {
                                    Circle()
                                        .fill(appState.exploitStatus.isSuccess ? NoxTheme.emerald : NoxTheme.gold)
                                        .frame(width: 9, height: 9)
                                        .shadow(color: (appState.exploitStatus.isSuccess ? NoxTheme.emerald : NoxTheme.gold).opacity(0.8), radius: 5)
                                }
                            }
                        }
                        .padding(15)
                        .background(
                            LinearGradient(colors: [NoxTheme.cardElevated, NoxTheme.card], startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 20)
                        )
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.cardBorder(active: true), lineWidth: 1))

                        // Mode selector pill bar
                        HStack(spacing: 6) {
                            modePill(title: manifest.config.mode1Label, key: "mode1")
                            modePill(title: manifest.config.mode2Label, key: "mode2")
                        }
                        .padding(5)
                        .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(NoxTheme.border, lineWidth: 1))

                        // Key Type / File Type filter pills (shown when VIP has multiple types)
                        if isVipKey && availableFileTypes.count > 1 {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    fileTypeChip(label: "Tất cả dạng", value: "ALL", color: NoxTheme.gold)
                                    ForEach(availableFileTypes, id: \.self) { ft in
                                        fileTypeChip(label: NoxTheme.typeLabel(ft), value: ft, color: NoxTheme.typeColor(ft))
                                    }
                                }
                            }
                        }

                        // Search bar
                        HStack(spacing: 10) {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(NoxTheme.gold.opacity(0.8))
                            TextField("Tìm chức năng hoặc ứng dụng đích...", text: $searchText)
                                .font(.subheadline)
                                .foregroundStyle(NoxTheme.textPrimary)
                            if !searchText.isEmpty {
                                Button { searchText = "" } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(NoxTheme.textMuted)
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 15))
                        .overlay(RoundedRectangle(cornerRadius: 15).stroke(NoxTheme.border, lineWidth: 1))

                        // Category chips
                        if !manifest.config.categories.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    categoryChip(label: "Tất cả", value: "ALL")
                                    ForEach(manifest.config.categories, id: \.self) { cat in
                                        categoryChip(label: cat, value: cat)
                                    }
                                }
                            }
                        }

                        // Status filter & count header
                        HStack(spacing: 8) {
                            Text("CHỨC NĂNG (\(filtered.count))")
                                .font(.caption.weight(.bold))
                                .tracking(1.1)
                                .foregroundStyle(NoxTheme.textMuted)
                            Spacer()
                            statusChip(label: "Tất cả", value: "all")
                            statusChip(label: "Đang bật", value: "on")
                            statusChip(label: "Đã tắt", value: "off")
                        }
                        .padding(.top, 2)

                        // Feature Cards
                        if filtered.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "sparkles.rectangle.stack")
                                    .font(.title2)
                                    .foregroundStyle(NoxTheme.gold.opacity(0.6))
                                Text("Không có chức năng phù hợp bộ lọc.")
                                    .font(.footnote)
                                    .foregroundStyle(NoxTheme.textMuted)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 38)
                            .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 20))
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.border, lineWidth: 1))
                        } else {
                            ForEach(filtered) { pkg in
                                let isOn = engine.appliedIDs.contains(pkg.id)
                                let ftColor = NoxTheme.typeColor(pkg.fileType)
                                let ftLabel = NoxTheme.typeLabel(pkg.fileType, fallback: pkg.fileTypeLabel)
                                VStack(alignment: .leading, spacing: 11) {
                                    HStack(alignment: .center, spacing: 12) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 13)
                                                .fill(isOn ? NoxTheme.goldSoft : NoxTheme.cardDeep)
                                                .frame(width: 44, height: 44)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 13)
                                                        .stroke(isOn ? NoxTheme.borderGold : NoxTheme.border, lineWidth: 1)
                                                )
                                            Image(systemName: NoxTheme.typeIcon(pkg.fileType))
                                                .font(.callout.weight(.semibold))
                                                .foregroundStyle(isOn ? NoxTheme.goldBright : ftColor)
                                        }

                                        VStack(alignment: .leading, spacing: 4) {
                                            HStack(spacing: 6) {
                                                Text(pkg.name)
                                                    .font(.subheadline.weight(.bold))
                                                    .foregroundStyle(NoxTheme.textPrimary)
                                                    .lineLimit(1)
                                                Text(ftLabel)
                                                    .font(.system(size: 10, weight: .bold))
                                                    .padding(.horizontal, 7)
                                                    .padding(.vertical, 2)
                                                    .background(ftColor.opacity(0.16), in: Capsule())
                                                    .foregroundStyle(ftColor)
                                            }
                                            HStack(spacing: 5) {
                                                Text(pkg.targetAppName)
                                                    .foregroundStyle(NoxTheme.gold)
                                                    .fontWeight(.semibold)
                                                Text("·").foregroundStyle(NoxTheme.textMuted)
                                                Text("v\(pkg.version)").foregroundStyle(NoxTheme.textMuted)
                                                Text("·").foregroundStyle(NoxTheme.textMuted)
                                                Text(pkg.category).foregroundStyle(NoxTheme.textMuted)
                                            }
                                            .font(.caption)
                                            .lineLimit(1)
                                        }

                                        Spacer(minLength: 4)

                                        if engine.busyID == pkg.id {
                                            ProgressView().tint(NoxTheme.gold)
                                        } else {
                                            Toggle("", isOn: Binding(
                                                get: { isOn },
                                                set: { _ in
                                                    Task { await engine.togglePackage(pkg, appState: appState) }
                                                }
                                            ))
                                            .labelsHidden()
                                            .tint(NoxTheme.gold)
                                        }
                                    }

                                    if isOn {
                                        Divider().background(NoxTheme.border)
                                        HStack {
                                            Label("Đang hoạt động", systemImage: "checkmark.circle.fill")
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(NoxTheme.emerald)
                                            Spacer()
                                            Button {
                                                Task { await engine.togglePackage(pkg, forceApply: true, appState: appState) }
                                            } label: {
                                                Label("Áp dụng lại", systemImage: "arrow.triangle.2.circlepath")
                                                    .font(.caption2.weight(.bold))
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 5)
                                                    .background(NoxTheme.sky.opacity(0.14), in: Capsule())
                                                    .foregroundStyle(NoxTheme.sky)
                                            }
                                            .disabled(engine.busyID == pkg.id)
                                        }
                                    }
                                }
                                .padding(14)
                                .background(
                                    isOn
                                        ? LinearGradient(colors: [NoxTheme.cardElevated, NoxTheme.card], startPoint: .topLeading, endPoint: .bottomTrailing)
                                        : LinearGradient(colors: [NoxTheme.card, NoxTheme.card], startPoint: .top, endPoint: .bottom),
                                    in: RoundedRectangle(cornerRadius: 20)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(NoxTheme.cardBorder(active: isOn), lineWidth: 1)
                                )
                                .shadow(color: isOn ? NoxTheme.gold.opacity(0.10) : Color.clear, radius: 12, y: 4)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("NOX KING")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task {
                            engine.showTopToast(kind: .loading, title: "Đang đồng bộ", message: "Cập nhật danh sách NOX KING...", autoDismiss: nil)
                            await engine.activateKey(manifest.key.code)
                            engine.showTopToast(kind: .enabled, title: "Đồng bộ hoàn tất", message: "Dữ liệu NOX KING đã được cập nhật", autoDismiss: 2.5)
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(NoxTheme.gold)
                    }
                }
            }
            .alert("Nhập mật khẩu gói NOX KING", isPresented: Binding(
                get: { passwordPromptPkg != nil || engine.passwordPromptPackage != nil },
                set: {
                    if !$0 {
                        passwordPromptPkg = nil
                        engine.passwordPromptPackage = nil
                    }
                }
            )) {
                SecureField("Mật khẩu", text: $packagePassword)
                Button("Xác nhận") {
                    if let pkg = passwordPromptPkg ?? engine.passwordPromptPackage {
                        let pw = packagePassword
                        passwordPromptPkg = nil
                        engine.passwordPromptPackage = nil
                        Task { await engine.togglePackage(pkg, password: pw, forceApply: true, appState: appState) }
                    }
                }
                Button("Huỷ", role: .cancel) {
                    passwordPromptPkg = nil
                    engine.passwordPromptPackage = nil
                }
            }
        }
    }

    private func modePill(title: String, key: String) -> some View {
        let active = selectedMode == key
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) { selectedMode = key }
        } label: {
            Text(title)
                .font(.subheadline.weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    active ? AnyShapeStyle(NoxTheme.goldGradient) : AnyShapeStyle(Color.clear),
                    in: RoundedRectangle(cornerRadius: 12)
                )
                .foregroundStyle(active ? .black : NoxTheme.textMuted)
        }
    }

    private func fileTypeChip(label: String, value: String, color: Color) -> some View {
        let active = selectedFileType == value
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) { selectedFileType = value }
        } label: {
            Text(label)
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(active ? color.opacity(0.20) : NoxTheme.card, in: Capsule())
                .overlay(Capsule().stroke(active ? color.opacity(0.65) : NoxTheme.border, lineWidth: 1))
                .foregroundStyle(active ? color : NoxTheme.textMuted)
        }
    }

    private func categoryChip(label: String, value: String) -> some View {
        let active = selectedCategory == value
        return Button { selectedCategory = value } label: {
            Text(label)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(active ? NoxTheme.goldSoft : NoxTheme.card, in: Capsule())
                .overlay(Capsule().stroke(active ? NoxTheme.borderGold : NoxTheme.border, lineWidth: 1))
                .foregroundStyle(active ? NoxTheme.gold : NoxTheme.textMuted)
        }
    }

    private func statusChip(label: String, value: String) -> some View {
        let active = statusFilter == value
        return Button { statusFilter = value } label: {
            Text(label)
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(active ? NoxTheme.goldSoft : NoxTheme.card, in: Capsule())
                .overlay(Capsule().stroke(active ? NoxTheme.borderGold : NoxTheme.border, lineWidth: 1))
                .foregroundStyle(active ? NoxTheme.gold : NoxTheme.textMuted)
        }
    }
}

private struct NoxGuidesTab: View {
    let guides: [NoxGuideItem]

    var body: some View {
        NavigationStack {
            ZStack {
                NoxTheme.canvasGradient.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 14) {
                        if guides.isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "book.closed")
                                    .font(.title2)
                                    .foregroundStyle(NoxTheme.textMuted)
                                Text("Chưa có bài hướng dẫn nào.")
                                    .font(.footnote)
                                    .foregroundStyle(NoxTheme.textMuted)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 42)
                            .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 20))
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.border, lineWidth: 1))
                        } else {
                            ForEach(Array(guides.enumerated()), id: \.element.id) { gIdx, guide in
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("HƯỚNG DẪN \(String(format: "%02d", gIdx + 1))")
                                        .font(.caption2.weight(.bold))
                                        .tracking(1.3)
                                        .foregroundStyle(NoxTheme.gold)

                                    Text(guide.title)
                                        .font(.headline)
                                        .foregroundStyle(NoxTheme.textPrimary)

                                    if !guide.summary.isEmpty {
                                        Text(guide.summary)
                                            .font(.subheadline)
                                            .foregroundStyle(NoxTheme.textMuted)
                                    }

                                    VStack(alignment: .leading, spacing: 8) {
                                        ForEach(Array(guide.steps.enumerated()), id: \.offset) { idx, step in
                                            HStack(alignment: .top, spacing: 9) {
                                                Text("\(idx + 1)")
                                                    .font(.caption2.weight(.bold))
                                                    .frame(width: 22, height: 22)
                                                    .background(NoxTheme.goldSoft, in: Circle())
                                                    .foregroundStyle(NoxTheme.gold)
                                                Text(step)
                                                    .font(.footnote)
                                                    .foregroundStyle(NoxTheme.textPrimary)
                                            }
                                        }
                                    }

                                    if let videoURL = URL(string: guide.videoUrl), !guide.videoUrl.isEmpty {
                                        Link(destination: videoURL) {
                                            Label("Xem video hướng dẫn", systemImage: "play.circle.fill")
                                                .font(.caption.weight(.bold))
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 8)
                                                .background(NoxTheme.goldSoft, in: Capsule())
                                                .foregroundStyle(NoxTheme.gold)
                                        }
                                        .padding(.top, 4)
                                    }
                                }
                                .padding(16)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 20))
                                .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.cardBorder(), lineWidth: 1))
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Hướng dẫn")
        }
    }
}

private struct NoxProfileTab: View {
    @ObservedObject var engine: NoxKingEngine
    let manifest: NoxManifestResponse
    @ObservedObject var appState: AppState
    @State private var showFullKey = false
    @State private var showServerURL = false
    @State private var showServerSheet = false
    @State private var copiedKey = false

    private var expiryDisplay: (dateText: String, remainingText: String) {
        guard let raw = manifest.key.expiresAt,
              let date = ISO8601DateFormatter().date(from: raw) else {
            return ("Không giới hạn", "Vĩnh viễn")
        }
        let fmt = DateFormatter()
        fmt.dateFormat = "dd/MM/yyyy"
        let diff = date.timeIntervalSinceNow
        let days = diff > 0 ? Int(ceil(diff / 86400)) : 0
        return (fmt.string(from: date), diff > 0 ? "\(days) ngày" : "Đã hết hạn")
    }

    private var tierBadgeText: String {
        ((manifest.key.keyTier ?? "").lowercased() == "vip" || (manifest.key.keyType ?? "vip").lowercased() == "vip") ? "KEY VIP" : "KEY THƯỜNG"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NoxTheme.canvasGradient.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        // Black & Gold Luxury Membership Card
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(NoxTheme.goldSoft)
                                        .frame(width: 56, height: 56)
                                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(NoxTheme.borderGold, lineWidth: 1))
                                    Image(systemName: NoxTheme.typeIcon(manifest.key.keyType))
                                        .font(.title2)
                                        .foregroundStyle(NoxTheme.goldGradient)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Text("NOX KING")
                                            .font(.headline.weight(.black))
                                            .foregroundStyle(NoxTheme.textPrimary)
                                        Text(tierBadgeText)
                                            .font(.caption2.weight(.bold))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(NoxTheme.goldGradient, in: Capsule())
                                            .foregroundStyle(.black)
                                    }
                                    HStack(spacing: 6) {
                                        Text(NoxTheme.typeLabel(manifest.key.keyType, fallback: manifest.key.keyTypeLabel))
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(NoxTheme.typeColor(manifest.key.keyType))
                                        Text("·").foregroundStyle(NoxTheme.textMuted)
                                        Text(manifest.key.label)
                                            .font(.caption)
                                            .foregroundStyle(NoxTheme.textMuted)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer()
                            }

                            HStack {
                                Label("Đã xác thực · Khoá 1 máy", systemImage: "checkmark.seal.fill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(NoxTheme.emerald)
                                Spacer()
                                Text(expiryDisplay.remainingText)
                                    .font(.caption.monospaced().weight(.bold))
                                    .foregroundStyle(NoxTheme.gold)
                            }
                        }
                        .padding(18)
                        .background(
                            LinearGradient(colors: [NoxTheme.cardElevated, NoxTheme.cardDeep], startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 22)
                        )
                        .overlay(RoundedRectangle(cornerRadius: 22).stroke(NoxTheme.cardBorder(active: true), lineWidth: 1.2))
                        .shadow(color: NoxTheme.gold.opacity(0.14), radius: 16, y: 6)

                        // Key Card
                        VStack(alignment: .leading, spacing: 12) {
                            Text("KEY KÍCH HOẠT")
                                .font(.caption2.weight(.bold))
                                .tracking(1.3)
                                .foregroundStyle(NoxTheme.gold)

                            HStack(spacing: 8) {
                                Text(showFullKey ? manifest.key.code : "••••  ••••  ••••")
                                    .font(.subheadline.monospaced().weight(.semibold))
                                    .foregroundStyle(NoxTheme.textPrimary)
                                    .lineLimit(1)
                                Spacer()
                                Button { showFullKey.toggle() } label: {
                                    Image(systemName: showFullKey ? "eye.slash" : "eye")
                                        .foregroundStyle(NoxTheme.gold)
                                        .frame(width: 34, height: 34)
                                        .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 9))
                                }
                                Button {
                                    UIPasteboard.general.string = manifest.key.code
                                    copiedKey = true
                                    engine.showTopToast(kind: .enabled, title: "Đã sao chép Key", message: "Mã Key đã được lưu vào bộ nhớ tạm", autoDismiss: 2.0)
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copiedKey = false }
                                } label: {
                                    Image(systemName: copiedKey ? "checkmark" : "doc.on.doc")
                                        .foregroundStyle(copiedKey ? NoxTheme.emerald : NoxTheme.textMuted)
                                        .frame(width: 34, height: 34)
                                        .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 9))
                                }
                            }
                            .padding(12)
                            .background(NoxTheme.cardDeep, in: RoundedRectangle(cornerRadius: 13))

                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Ngày hết hạn")
                                        .font(.caption2)
                                        .foregroundStyle(NoxTheme.textMuted)
                                    Text(expiryDisplay.dateText)
                                        .font(.subheadline.monospaced().weight(.semibold))
                                        .foregroundStyle(NoxTheme.textPrimary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("Thời hạn còn lại")
                                        .font(.caption2)
                                        .foregroundStyle(NoxTheme.textMuted)
                                    Text(expiryDisplay.remainingText)
                                        .font(.subheadline.monospaced().weight(.bold))
                                        .foregroundStyle(NoxTheme.gold)
                                }
                            }
                        }
                        .padding(16)
                        .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.cardBorder(), lineWidth: 1))

                        // Device Card
                        VStack(alignment: .leading, spacing: 10) {
                            Text("THIẾT BỊ ĐANG KHOÁ")
                                .font(.caption2.weight(.bold))
                                .tracking(1.3)
                                .foregroundStyle(NoxTheme.textMuted)
                            profileRow("Tên máy", AppInfo.hardwareDisplayName)
                            profileRow("Hệ điều hành", "iOS \(AppInfo.osVersion)")
                            profileRow("Lõi NOX KING", appState.exploitStatus.isSuccess ? "Đã sẵn sàng" : "Chờ kích hoạt")
                            profileRow("Mã phần cứng", engine.hardwareDeviceID)
                        }
                        .padding(16)
                        .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.cardBorder(), lineWidth: 1))

                        // Security & Sync Card
                        VStack(alignment: .leading, spacing: 10) {
                            Text("ĐỒNG BỘ & BẢO MẬT")
                                .font(.caption2.weight(.bold))
                                .tracking(1.3)
                                .foregroundStyle(NoxTheme.textMuted)
                            profileRow("Phiên bản", "NOX KING v2.4 Luxury")
                            profileRow("Bảo vệ", "AES-256-GCM · Anti-Debug")

                            if NoxKingEngine.showServerLinkButton {
                                HStack(spacing: 8) {
                                    Text("Link máy chủ")
                                        .font(.footnote)
                                        .foregroundStyle(NoxTheme.textMuted)
                                    Spacer()
                                    Text(showServerURL ? engine.serverBaseURL : noxMaskedURL(engine.serverBaseURL))
                                        .font(.caption.monospaced())
                                        .foregroundStyle(NoxTheme.textPrimary)
                                        .lineLimit(1)
                                    Button { showServerURL.toggle() } label: {
                                        Image(systemName: showServerURL ? "eye.slash" : "eye")
                                            .font(.caption)
                                            .foregroundStyle(NoxTheme.gold)
                                    }
                                    Button { showServerSheet = true } label: {
                                        Image(systemName: "slider.horizontal.3")
                                            .font(.caption)
                                            .foregroundStyle(NoxTheme.sky)
                                    }
                                }
                            }

                            Button {
                                Task {
                                    engine.showTopToast(kind: .loading, title: "Đang đồng bộ", message: "Kiểm tra dữ liệu NOX KING...", autoDismiss: nil)
                                    await engine.activateKey(manifest.key.code)
                                    engine.showTopToast(kind: .enabled, title: "Đã đồng bộ", message: "Danh sách NOX KING là mới nhất", autoDismiss: 2.5)
                                }
                            } label: {
                                Label("Đồng bộ lại dữ liệu", systemImage: "arrow.clockwise")
                                    .font(.subheadline.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(NoxTheme.goldSoft, in: RoundedRectangle(cornerRadius: 13))
                                    .foregroundStyle(NoxTheme.gold)
                            }
                            .padding(.top, 4)
                        }
                        .padding(16)
                        .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.cardBorder(), lineWidth: 1))

                        if !manifest.config.supportChannels.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("HỖ TRỢ")
                                    .font(.caption2.weight(.bold))
                                    .tracking(1.3)
                                    .foregroundStyle(NoxTheme.textMuted)
                                ForEach(manifest.config.supportChannels) { ch in
                                    if let url = URL(string: ch.url) {
                                        Link(destination: url) {
                                            HStack {
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(ch.title)
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundStyle(NoxTheme.textPrimary)
                                                    Text(ch.subtitle)
                                                        .font(.caption)
                                                        .foregroundStyle(NoxTheme.textMuted)
                                                }
                                                Spacer()
                                                Image(systemName: "arrow.up.right")
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(NoxTheme.gold)
                                            }
                                            .padding(12)
                                            .background(NoxTheme.cardDeep, in: RoundedRectangle(cornerRadius: 13))
                                        }
                                    }
                                }
                            }
                            .padding(16)
                            .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 20))
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.cardBorder(), lineWidth: 1))
                        }

                        Button {
                            engine.logoutKey()
                        } label: {
                            Label("Đăng xuất Key", systemImage: "rectangle.portrait.and.arrow.right")
                                .font(.subheadline.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(NoxTheme.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(NoxTheme.danger.opacity(0.35), lineWidth: 1))
                                .foregroundStyle(NoxTheme.danger)
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Hồ sơ")
            .sheet(isPresented: $showServerSheet) {
                NoxServerSheet(engine: engine)
            }
        }
    }

    private func profileRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.footnote)
                .foregroundStyle(NoxTheme.textMuted)
            Spacer()
            Text(value)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(NoxTheme.textPrimary)
                .lineLimit(1)
        }
    }
}

private extension Data {
    init(hexString: String) {
        var bytes = [UInt8]()
        var idx = hexString.startIndex
        while idx < hexString.endIndex {
            guard let next = hexString.index(idx, offsetBy: 2, limitedBy: hexString.endIndex) else {
                break
            }
            if let byte = UInt8(hexString[idx..<next], radix: 16) {
                bytes.append(byte)
            }
            idx = next
        }
        self.init(bytes)
    }
}