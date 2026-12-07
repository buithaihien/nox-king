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
            throw NSError(domain: "NoxKing", code: 415, userInfo: [NSLocalizedDescriptionKey: "Gói ZIP .3105 thiếu manifest.json hợp lệ."])
        }

        let name = (json["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Gói NOX KING"
        let bundles = (json["bundleIdentifiers"] as? [String]) ?? (json["bundleIds"] as? [String]) ?? []
        guard !bundles.isEmpty else {
            throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói .3105 chưa khai báo Bundle ID ứng dụng đích."])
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
            throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói .3105 không chứa tệp áp dụng hợp lệ."])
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
            throw NSError(domain: "NoxKing", code: 415, userInfo: [NSLocalizedDescriptionKey: "Tệp không đúng định dạng .3105 (thiếu header 3105PATCH)."])
        }
        let env = try PropertyListDecoder().decode(FlexEnvelope.self, from: Data(data.dropFirst(magic.count)))
        let contentKey: Data
        if env.isPasswordProtected {
            guard let pw = password, !pw.isEmpty,
                  let salt = env.kdfSalt,
                  let iterations = env.kdfIterations,
                  let wrapped = env.wrappedContentKey else {
                throw NSError(domain: "NoxKing", code: 401, userInfo: [NSLocalizedDescriptionKey: "Gói .3105 (v\(env.schemaVersion)) yêu cầu mật khẩu."])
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
                throw NSError(domain: "NoxKing", code: 403, userInfo: [NSLocalizedDescriptionKey: "Sai mật khẩu hoặc không mở được khoá gói .3105 (schema v\(env.schemaVersion))."])
            }
            contentKey = k
        } else {
            guard let pub = env.publicContentKey, pub.count == 32 else {
                throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói .3105 (schema v\(env.schemaVersion)) thiếu khoá công khai."])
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
            throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Không giải mã được nội dung .3105 (schema v\(env.schemaVersion))."])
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
            throw NSError(domain: "NoxKing", code: 500, userInfo: [NSLocalizedDescriptionKey: "Lỗi PBKDF2 giải mã gói .3105."])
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

@MainActor
final class NoxKingEngine: ObservableObject {
    static let defaultServerBaseURL = "https://tanglikeff.scaninfo.vn"

    @Published var serverBaseURL: String = {
        let saved = UserDefaults.standard.string(forKey: "noxking.serverUrl")?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let saved, !saved.isEmpty {
            return saved
        }
        return "https://tanglikeff.scaninfo.vn"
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
            statusText = "Địa chỉ máy chủ không hợp lệ: \(serverBaseURL)"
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
                    statusText = "Link máy chủ đang bị chặn đăng nhập Google (ais-dev). Hãy bấm nút Máy chủ bên dưới để đổi sang link công khai (ais-pre hoặc tên miền hosting)."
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
            statusText = "Đang khởi chạy lõi 3105 (chờ 10–30 giây)..."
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
                return "Không ghi được tệp cho \(pkgName). Hãy tắt hoàn toàn app/game đích khỏi đa nhiệm, kiểm tra trạng thái Lõi 3105 rồi thử lại."
            case .unsafeTargetPath:
                return "Đường dẫn đích trong gói \(pkgName) không hợp lệ hoặc container chưa được hỗ trợ."
            case .invalidPasswordOrCorruptedPackage:
                return "Sai mật khẩu hoặc tệp \(pkgName) bị lỗi cấu trúc .3105."
            default:
                return "Lỗi 3105 (\(pkgName)): \(patchErr.localizedDescription)"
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
        statusText = enable ? "Đang tải & áp dụng \(pkg.name)..." : "Đang khôi phục gốc cho \(pkg.name)..."
        defer { busyID = nil }

        await ensureExploitReady(appState: appState)

        do {
            if enable {
                let fetched = try await fetchAndDecryptPackageWithRefresh(pkg, manifest: &currentManifest)
                let effectivePassword = (password?.isEmpty == false) ? password : fetched.packagePassword
                try await NoxKingPatchBridge.applyPackage(packageID: pkg.id, data: fetched.data, password: effectivePassword)
                appliedIDs.insert(pkg.id)
                statusIsError = false
                statusText = "Đã áp dụng thành công \(pkg.name)."
            } else {
                let cached = try? await fetchAndDecryptPackageWithRefresh(pkg, manifest: &currentManifest)
                let effectivePassword = (password?.isEmpty == false) ? password : cached?.packagePassword
                try await NoxKingPatchBridge.restorePackage(packageID: pkg.id, data: cached?.data, password: effectivePassword)
                appliedIDs.remove(pkg.id)
                statusIsError = false
                statusText = "Đã khôi phục tệp gốc cho \(pkg.name)."
            }
            try? await syncPackageToggle(manifest: currentManifest, patchId: pkg.id, applied: enable)
        } catch let nsErr as NSError where nsErr.domain == "NoxKing" && nsErr.code == 401 {
            statusIsError = true
            statusText = "Gói \(pkg.name) có đặt mật khẩu — vui lòng nhập mật khẩu để mở."
            passwordPromptPackage = pkg
        } catch {
            statusIsError = true
            statusText = formatApplyError(error, pkgName: pkg.name)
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

struct NoxKingRootView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var engine = NoxKingEngine()
    @State private var inputKey = ""
    @State private var showServerAlert = false
    @State private var draftServerURL = ""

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
                .tint(Color(red: 0.94, green: 0.72, blue: 0.25))
            } else {
                NavigationStack {
                    ZStack {
                        Color(red: 0.03, green: 0.04, blue: 0.07).ignoresSafeArea()
                        VStack(spacing: 18) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 46))
                                .foregroundStyle(Color(red: 0.94, green: 0.72, blue: 0.25))
                            Text("NOX KING")
                                .font(.title.bold())
                                .tracking(2)
                            Text("Kích hoạt Key độc quyền · Khoá 1 thiết bị")
                                .font(.footnote)
                                .foregroundStyle(.secondary)

                            TextField("NXK-XXXX-XXXX-XXXX", text: $inputKey)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .font(.body.monospaced())
                                .padding()
                                .background(Color(red: 0.08, green: 0.10, blue: 0.15), in: RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.1), lineWidth: 1))

                            if !engine.statusText.isEmpty {
                                Text(engine.statusText)
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                                    .multilineTextAlignment(.center)
                            }

                            Button {
                                Task { await engine.activateKey(inputKey) }
                            } label: {
                                Text(engine.isLoading ? "Đang xác thực..." : "Kích hoạt ngay")
                                    .fontWeight(.semibold)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(Color(red: 0.94, green: 0.72, blue: 0.25))
                            .foregroundStyle(.black)
                            .disabled(engine.isLoading)

                            Button {
                                draftServerURL = engine.serverBaseURL
                                showServerAlert = true
                            } label: {
                                Label("Cài đặt link máy chủ", systemImage: "server.rack")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.top, 4)
                        }
                        .padding(24)
                    }
                    .alert("Link máy chủ NOX KING", isPresented: $showServerAlert) {
                        TextField("https://ten-mien-cua-ban", text: $draftServerURL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Button("Lưu") {
                            engine.updateServerURL(draftServerURL)
                        }
                        Button("Huỷ", role: .cancel) {}
                    } message: {
                        Text("Nhập link máy chủ công khai (tên miền hosting hoặc Shared App URL ais-pre-...).")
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
    @State private var selectedCategory = "ALL"
    @State private var statusFilter = "all"
    @State private var searchText = ""
    @State private var passwordPromptPkg: NoxServerPackage?
    @State private var packagePassword = ""

    var filtered: [NoxServerPackage] {
        manifest.patches.filter { pkg in
            let isOn = engine.appliedIDs.contains(pkg.id)
            let matchesStatus =
                statusFilter == "all" ||
                (statusFilter == "on" && isOn) ||
                (statusFilter == "off" && !isOn)
            return pkg.modeKey == selectedMode &&
                matchesStatus &&
                (selectedCategory == "ALL" || pkg.category == selectedCategory) &&
                (searchText.isEmpty || pkg.name.localizedCaseInsensitiveContains(searchText) || pkg.targetAppName.localizedCaseInsensitiveContains(searchText))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Label("Lõi 3105", systemImage: appState.exploitStatus.isSuccess ? "checkmark.shield.fill" : "shield.lefthalf.filled")
                            .font(.footnote.weight(.semibold))
                        Spacer()
                        if appState.kernelExploitRunning {
                            ProgressView().controlSize(.small)
                        } else {
                            Text(appState.exploitStatus.displayText)
                                .font(.caption)
                                .foregroundStyle(appState.exploitStatus.isSuccess ? .green : .secondary)
                        }
                    }
                    if !engine.statusText.isEmpty {
                        Text(engine.statusText)
                            .font(.footnote)
                            .foregroundStyle(engine.statusIsError ? .red : .green)
                    }
                }

                Section {
                    Picker("Chế độ", selection: $selectedMode) {
                        Text(manifest.config.mode1Label).tag("mode1")
                        Text(manifest.config.mode2Label).tag("mode2")
                    }
                    .pickerStyle(.segmented)

                    Picker("Danh mục", selection: $selectedCategory) {
                        Text("Tất cả danh mục").tag("ALL")
                        ForEach(manifest.config.categories, id: \.self) { cat in
                            Text(cat).tag(cat)
                        }
                    }

                    Picker("Trạng thái", selection: $statusFilter) {
                        Text("Tất cả").tag("all")
                        Text("Đang bật").tag("on")
                        Text("Đã tắt").tag("off")
                    }
                    .pickerStyle(.segmented)
                }

                Section("Danh sách gói .3105 (\(filtered.count))") {
                    if filtered.isEmpty {
                        Text("Không có chức năng phù hợp bộ lọc.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(filtered) { pkg in
                        let isOn = engine.appliedIDs.contains(pkg.id)
                        VStack(alignment: .leading, spacing: 6) {
                            Toggle(isOn: Binding(
                                get: { isOn },
                                set: { _ in
                                    Task { await engine.togglePackage(pkg, appState: appState) }
                                }
                            )) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(pkg.name).font(.headline)
                                    Text("Đích: \(pkg.targetAppName) · v\(pkg.version) · \(pkg.category)")
                                        .font(.caption)
                                        .foregroundStyle(Color(red: 0.94, green: 0.72, blue: 0.25))
                                }
                            }
                            .disabled(engine.busyID == pkg.id)

                            if isOn {
                                Button {
                                    Task { await engine.togglePackage(pkg, forceApply: true, appState: appState) }
                                } label: {
                                    Label("Áp dụng lại tệp vào máy", systemImage: "arrow.triangle.2.circlepath")
                                        .font(.caption.weight(.medium))
                                }
                                .buttonStyle(.borderless)
                                .foregroundStyle(.cyan)
                                .disabled(engine.busyID == pkg.id)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Tìm chức năng...")
            .navigationTitle(manifest.config.serverName)
            .toolbar {
                Button {
                    Task { await engine.activateKey(manifest.key.code) }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .alert("Nhập mật khẩu gói .3105", isPresented: Binding(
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
}

private struct NoxGuidesTab: View {
    let guides: [NoxGuideItem]

    var body: some View {
        NavigationStack {
            List(guides) { guide in
                VStack(alignment: .leading, spacing: 6) {
                    Text(guide.title).font(.headline)
                    if !guide.summary.isEmpty {
                        Text(guide.summary).font(.subheadline).foregroundStyle(.secondary)
                    }
                    ForEach(Array(guide.steps.enumerated()), id: \.offset) { idx, step in
                        Text("\(idx + 1). \(step)").font(.footnote)
                    }
                    if let videoURL = URL(string: guide.videoUrl), !guide.videoUrl.isEmpty {
                        Link("Xem video hướng dẫn", destination: videoURL)
                            .font(.footnote.bold())
                            .foregroundStyle(Color(red: 0.94, green: 0.72, blue: 0.25))
                    }
                }
                .padding(.vertical, 4)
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

    var body: some View {
        NavigationStack {
            List {
                Section("Key kích hoạt") {
                    LabeledContent("Gói", value: manifest.key.label)
                    HStack {
                        Text("Mã Key")
                        Spacer()
                        Text(showFullKey ? manifest.key.code : "••••  ••••  ••••")
                            .font(.footnote.monospaced())
                        Button {
                            showFullKey.toggle()
                        } label: {
                            Image(systemName: showFullKey ? "eye.slash" : "eye")
                        }
                    }
                    LabeledContent("Ngày hết hạn", value: expiryDisplay.dateText)
                    LabeledContent("Còn lại", value: expiryDisplay.remainingText)
                }

                Section("Thiết bị đang khoá") {
                    LabeledContent("Tên máy", value: AppInfo.hardwareDisplayName)
                    LabeledContent("Hệ điều hành", value: "iOS \(AppInfo.osVersion)")
                    LabeledContent("Lõi 3105", value: appState.exploitStatus.displayText)
                    LabeledContent("Mã phần cứng", value: engine.hardwareDeviceID)
                }

                Section("Đồng bộ & Bảo mật") {
                    LabeledContent("Phiên bản lõi", value: "NOX KING v2.2 (Schema .3105 v1–v12+)")
                    LabeledContent("Bảo vệ", value: "AES-256-GCM · Khoá 1 máy · Anti-Debug")
                    Button("Kiểm tra cập nhật") {
                        Task { await engine.activateKey(manifest.key.code) }
                    }
                }

                if !manifest.config.supportChannels.isEmpty {
                    Section("Hỗ trợ") {
                        ForEach(manifest.config.supportChannels) { ch in
                            if let url = URL(string: ch.url) {
                                Link(destination: url) {
                                    LabeledContent(ch.title, value: ch.subtitle)
                                }
                            }
                        }
                    }
                }

                Section {
                    Button("Đăng xuất Key", role: .destructive) {
                        engine.logoutKey()
                    }
                }
            }
            .navigationTitle("Hồ sơ")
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