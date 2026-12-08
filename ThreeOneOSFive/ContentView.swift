import CFNetwork
import CommonCrypto
import CryptoKit
import Darwin
import MachO
import Security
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
    let secTs: Int?
    let secNonce: String?
    let secSig: String?
}

struct NoxWhitelistResponse: Codable {
    let deviceId: String
    let whitelisted: Bool
    let secTs: Int?
    let secNonce: String?
    let secSig: String?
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

enum NoxKeychain {
    private static let service = "com.noxking.secure.vault"
    private static let keyAccount = "active_license_key"

    static func saveKey(_ value: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: keyAccount
        ]
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
        NoxKeychain.deleteKey()
        NoxAntiTamper.wipeLocalTraces()
    }

    static func loadKey() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: keyAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var out: AnyObject?
        if SecItemCopyMatching(query as CFDictionary, &out) == errSecSuccess,
           let data = out as? Data,
           let str = String(data: data, encoding: .utf8), !str.isEmpty {
            return str
        }
        if let legacy = UserDefaults.standard.string(forKey: "noxking.key"), !legacy.isEmpty {
            saveKey(legacy)
            return legacy
        }
        return ""
    }

    static func deleteKey() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: keyAccount
        ]
        SecItemDelete(query as CFDictionary)
        UserDefaults.standard.removeObject(forKey: "noxking.key")
    }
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
        var info = kinfo_proc()
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        var size = MemoryLayout<kinfo_proc>.stride
        let res = sysctl(&mib, UInt32(mib.count), &info, &size, nil, 0)
        if res == 0 && (info.kp_proc.p_flag & P_TRACED) != 0 {
            return true
        }
        return false
    }

    static func hasSuspiciousDylib() -> Bool {
        let blocked: [String] = [
            "fri" + "da", "ssl" + "killswitch", "cyc" + "ript",
            "flex" + "ing", "lib" + "flex", "reveal" + "server",
            "igame" + "god", "sate" + "lla", "local" + "iapstore",
            "bfde" + "crypt", "foulde" + "crypt", "dumpde" + "crypted",
            "cyn" + "ject", "mobile" + "substrate", "substrate" + "loader",
            "tweak" + "inject", "lib" + "hooker", "elle" + "kit", "sub" + "stitute"
        ]
        let count = _dyld_image_count()
        for i in 0..<count {
            guard let cName = _dyld_get_image_name(i) else { continue }
            let lower = String(cString: cName).lowercased()
            for token in blocked {
                if lower.contains(token) {
                    return true
                }
            }
        }
        return false
    }

    static func isProxyActive() -> Bool {
        guard let cfDict = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any] else {
            return false
        }
        if let httpEn = cfDict["HTTPEnable"] as? Int, httpEn == 1,
           let host = cfDict["HTTPProxy"] as? String, !host.isEmpty { return true }
        if let httpsEn = cfDict["HTTPSEnable"] as? Int, httpsEn == 1,
           let host = cfDict["HTTPSProxy"] as? String, !host.isEmpty { return true }
        if let socksEn = cfDict["SOCKSEnable"] as? Int, socksEn == 1,
           let host = cfDict["SOCKSProxy"] as? String, !host.isEmpty { return true }
        if let pacEn = cfDict["ProxyAutoConfigEnable"] as? Int, pacEn == 1 { return true }
        return false
    }

    static func isFridaPortOpen() -> Bool {
        let sock = socket(AF_INET, SOCK_STREAM, 0)
        guard sock >= 0 else { return false }
        defer { close(sock) }
        var tv = timeval(tv_sec: 0, tv_usec: 120_000)
        setsockopt(sock, SOL_SOCKET, SO_SNDTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = UInt16(27042).bigEndian
        addr.sin_addr.s_addr = inet_addr("127.0.0.1")
        let result = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                connect(sock, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        return result == 0
    }

    static func securityThreatReason() -> String? {
        if isDebuggerAttached() {
            return "Phát hiện trình gỡ lỗi (Debugger) đang gắn vào ứng dụng."
        }
        if hasSuspiciousDylib() {
            return "Phát hiện công cụ can thiệp / Hook / Crack trong bộ nhớ."
        }
        if isFridaPortOpen() {
            return "Phát hiện dịch vụ phân tích bộ nhớ bất thường."
        }
        if isProxyActive() {
            return "Phát hiện Proxy / công cụ bắt gói tin mạng đang bật. Vui lòng tắt Proxy rồi thử lại."
        }
        return nil
    }

    static func wipeLocalTraces() {
        let fm = FileManager.default
        if let appSup = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let legacyVault = appSup.appendingPathComponent("NoxKingVault", isDirectory: true)
            if fm.fileExists(atPath: legacyVault.path) {
                try? fm.removeItem(at: legacyVault)
            }
        }
        let tmp = fm.temporaryDirectory
        if let items = try? fm.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil) {
            for item in items where item.lastPathComponent.hasPrefix("nk_zip_") {
                try? fm.removeItem(at: item)
            }
        }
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
        let zipURL = tempDir.appendingPathComponent("pkg.zip")
        defer {
            if let sz = (try? FileManager.default.attributesOfItem(atPath: zipURL.path)[.size] as? Int), sz > 0 {
                try? Data(repeating: 0, count: min(sz, 1_048_576)).write(to: zipURL, options: .atomic)
            }
            try? FileManager.default.removeItem(at: tempDir)
        }
        try data.write(to: zipURL, options: [.atomic, .completeFileProtection])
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
    private static let _encHost: [UInt8] = [53, 211, 73, 7, 160, 16, 180, 97, 51, 200, 69, 28, 186, 68, 252, 96, 46, 196, 92, 25, 186, 68, 253, 33, 115, 209, 83]
    private static let _encSig: [UInt8] = [56, 146, 91, 78, 183, 73, 172, 118, 57, 144, 92, 18, 177, 75, 249, 43, 63, 144, 91, 71, 224, 72, 162, 123, 100, 194, 89, 71, 230, 30, 250, 121, 101, 159, 95, 17, 183, 76, 249, 125, 101, 194, 89, 21, 231, 76, 248, 121, 105, 146, 14, 20, 176, 72, 162, 44, 107, 198, 15, 22, 177, 30, 173, 119]
    private static let _encMask: [UInt8] = [93, 167, 61, 119, 211, 42, 155, 78]
    private static func decodeBytes(_ enc: [UInt8]) -> String {
        let bytes = enc.enumerated().map { $0.element ^ _encMask[$0.offset % _encMask.count] }
        return String(bytes: bytes, encoding: .utf8) ?? ""
    }
    private static func decodeHost() -> String { decodeBytes(_encHost) }
    private static func decodeSigKey() -> String { decodeBytes(_encSig) }
    private let secureSession: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.connectionProxyDictionary = [:]
        cfg.urlCache = nil
        cfg.httpShouldSetCookies = false
        cfg.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        cfg.timeoutIntervalForRequest = 25
        return URLSession(configuration: cfg)
    }()
    @Published var securityBlockedReason: String?
    @Published var isDeviceWhitelisted = false
    @Published var isCheckingWhitelist = false

    init() {
        NoxAntiTamper.denyDebugger()
        NoxAntiTamper.wipeLocalTraces()
        self.licenseKey = NoxKeychain.loadKey()
        let threat = NoxAntiTamper.securityThreatReason()
        self.securityBlockedReason = threat
        if threat != nil {
            Task { @MainActor [weak self] in
                await self?.verifyWhitelistWithServer()
            }
        }
    }

    func effectiveThreatReason() -> String? {
        if isDeviceWhitelisted { return nil }
        return NoxAntiTamper.securityThreatReason()
    }

    func verifyWhitelistWithServer() async {
        guard let url = URL(string: "\(serverBaseURL)/api/client/whitelist-check") else { return }
        isCheckingWhitelist = true
        defer { isCheckingWhitelist = false }
        do {
            let reqNonce = makeNonce()
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 12
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.setValue(reqNonce, forHTTPHeaderField: "X-Nox-Nonce")
            req.setValue(String(Int(Date().timeIntervalSince1970)), forHTTPHeaderField: "X-Nox-Ts")
            req.httpBody = try JSONEncoder().encode(["deviceId": hardwareDeviceID])
            let (data, response) = try await secureSession.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return }
            let decoded = try JSONDecoder().decode(NoxWhitelistResponse.self, from: data)
            let sigKey = Self.decodeSigKey()
            if !sigKey.isEmpty {
                guard let ts = decoded.secTs,
                      let rNonce = decoded.secNonce,
                      let sig = decoded.secSig,
                      rNonce == reqNonce,
                      abs(Int(Date().timeIntervalSince1970) - ts) <= 300 else {
                    return
                }
                let msg = [rNonce, String(ts), decoded.deviceId, decoded.whitelisted ? "1" : "0"].joined(separator: "|")
                let mac = HMAC<SHA256>.authenticationCode(for: Data(msg.utf8), using: SymmetricKey(data: Data(sigKey.utf8)))
                let expectedHex = mac.map { String(format: "%02x", $0) }.joined()
                guard expectedHex.lowercased() == sig.lowercased() else { return }
            }
            if decoded.whitelisted {
                self.isDeviceWhitelisted = true
                self.securityBlockedReason = nil
            } else {
                self.isDeviceWhitelisted = false
                self.securityBlockedReason = NoxAntiTamper.securityThreatReason()
            }
        } catch {
            // Keep existing local security state if offline
        }
    }

    func recheckSecurity() {
        NoxAntiTamper.wipeLocalTraces()
        if isDeviceWhitelisted {
            self.securityBlockedReason = nil
            return
        }
        let threat = NoxAntiTamper.securityThreatReason()
        self.securityBlockedReason = threat
        if threat != nil {
            self.manifest = nil
            self.appliedIDs = []
            Task { @MainActor [weak self] in
                await self?.verifyWhitelistWithServer()
            }
        }
    }

    private func makeNonce() -> String {
        UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
    }

    private func verifyServerSignature(_ decoded: NoxManifestResponse, expectedNonce: String) -> Bool {
        let sigKey = Self.decodeSigKey()
        guard !sigKey.isEmpty else { return true }
        guard let ts = decoded.secTs,
              let rNonce = decoded.secNonce,
              let sig = decoded.secSig,
              !sig.isEmpty,
              rNonce == expectedNonce else {
            return false
        }
        let now = Int(Date().timeIntervalSince1970)
        guard abs(now - ts) <= 300 else { return false }
        let msg = [
            rNonce,
            String(ts),
            decoded.key.code,
            decoded.key.keyTier ?? (decoded.key.keyType == "vip" ? "vip" : "thuong"),
            decoded.key.keyType ?? "vip",
            decoded.key.deviceId ?? "",
            String(decoded.patches.count)
        ].joined(separator: "|")
        let mac = HMAC<SHA256>.authenticationCode(for: Data(msg.utf8), using: SymmetricKey(data: Data(sigKey.utf8)))
        let expectedHex = mac.map { String(format: "%02x", $0) }.joined()
        return expectedHex.lowercased() == sig.lowercased()
    }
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

    var serverBaseURL: String { Self.decodeHost() }
    @Published var licenseKey: String = ""
    @Published var manifest: NoxManifestResponse?
    @Published var appliedIDs: Set<String> = []
    @Published var busyID: String?
    @Published var isLoading = false
    @Published var statusText: String = ""

    func updateServerURL(_ raw: String) {}

    var hardwareDeviceID: String {
        UIDevice.current.identifierForVendor?.uuidString ?? "NOX-IOS-DEVICE"
    }



    func activateKey(_ rawKey: String) async {
        if let threat = effectiveThreatReason() {
            securityBlockedReason = threat
            statusText = threat
            return
        }
        let trimmed = rawKey.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !trimmed.isEmpty else {
            statusText = "Vui lòng nhập Key kích hoạt."
            return
        }
        guard let url = URL(string: "\(serverBaseURL)/api/client/activate") else {
            statusText = "Không thể kết nối máy chủ."
            return
        }

        isLoading = true
        statusText = ""
        defer { isLoading = false }

        do {
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 20
            let reqNonce = makeNonce()
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.setValue(reqNonce, forHTTPHeaderField: "X-Nox-Nonce")
            req.setValue(String(Int(Date().timeIntervalSince1970)), forHTTPHeaderField: "X-Nox-Ts")
            let body: [String: String] = [
                "key": trimmed,
                "deviceName": AppInfo.hardwareDisplayName,
                "deviceSystem": "iOS \(AppInfo.osVersion)",
                "deviceId": hardwareDeviceID
            ]
            req.httpBody = try JSONEncoder().encode(body)

            let (data, response) = try await secureSession.data(for: req)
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
            guard verifyServerSignature(decoded, expectedNonce: reqNonce) else {
                statusText = "Xác thực chữ ký máy chủ thất bại — từ chối phiên không hợp lệ."
                return
            }
            self.licenseKey = decoded.key.code
            self.manifest = decoded
            self.appliedIDs = Set(decoded.key.appliedPatchIds)
            NoxKeychain.saveKey(decoded.key.code)
        } catch {
            statusText = "Không thể kết nối máy chủ. Vui lòng kiểm tra mạng và thử lại."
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
        if let threat = effectiveThreatReason() {
            securityBlockedReason = threat
            manifest = nil
            appliedIDs = []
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
        if let threat = effectiveThreatReason() {
            throw NSError(domain: "NoxKing", code: 403, userInfo: [NSLocalizedDescriptionKey: threat])
        }
        if let token = manifest.clientToken,
           let hexKey = manifest.vaultKey,
           let vaultURL = URL(string: "\(serverBaseURL)/api/client/vault/\(pkg.id)") ?? pkg.encryptedUrl.flatMap(URL.init(string:)) {
            var req = URLRequest(url: vaultURL)
            req.timeoutInterval = 30
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            let (encData, response) = try await secureSession.data(for: req)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if !(200...299).contains(code) {
                let serverMsg = (try? JSONSerialization.jsonObject(with: encData) as? [String: Any])?["error"] as? String
                throw NSError(domain: "NoxKing", code: code, userInfo: [
                    NSLocalizedDescriptionKey: serverMsg ?? "Máy chủ từ chối tải dữ liệu (HTTP \(code))"
                ])
            }
            let payload = try JSONDecoder().decode(NoxEncryptedVaultPayload.self, from: encData)

            let symKey = SymmetricKey(data: Data(hexString: hexKey))
            guard let ivData = Data(base64Encoded: payload.iv),
                  let cipherData = Data(base64Encoded: payload.ciphertext),
                  let tagData = Data(base64Encoded: payload.tag) else {
                throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói mã hoá bị hỏng."])
            }
            let nonce = try AES.GCM.Nonce(data: ivData)
            let sealedBox = try AES.GCM.SealedBox(nonce: nonce, ciphertext: cipherData, tag: tagData)
            let decrypted = try AES.GCM.open(sealedBox, using: symKey)
            try verifySha256(decrypted, expected: payload.sha256, fileName: payload.fileName)
            return (decrypted, payload.packagePassword)
        }

        guard let remoteURL = URL(string: pkg.downloadUrl) else {
            throw NSError(domain: "NoxKing", code: 400, userInfo: [NSLocalizedDescriptionKey: "Không thể tải gói dữ liệu."])
        }
        let (data, response) = try await secureSession.data(from: remoteURL)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw NSError(domain: "NoxKing", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Không tải được tệp từ máy chủ (HTTP \(http.statusCode))."])
        }
        try verifySha256(data, expected: pkg.sha256, fileName: pkg.fileName)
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
        _ = try await secureSession.data(for: req)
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
        .background(RoundedRectangle(cornerRadius: 20).fill(NoxTheme.cardElevated.opacity(0.96)))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(accentColor.opacity(0.50), lineWidth: 1.1))
        .shadow(color: Color.black.opacity(0.55), radius: 18, y: 8)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .onTapGesture {
            if toast.kind != .loading { onDismiss() }
        }
    }
}

private struct NoxSecurityLockView: View {
    let reason: String
    let deviceUID: String
    let isChecking: Bool
    let onRetry: () -> Void
    @State private var copiedUID = false

    var body: some View {
        ZStack {
            NoxTheme.canvasGradient.ignoresSafeArea()
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(NoxTheme.danger.opacity(0.16))
                        .frame(width: 84, height: 84)
                        .overlay(Circle().stroke(NoxTheme.danger.opacity(0.45), lineWidth: 1.5))
                    Image(systemName: "shield.slash.fill")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundStyle(NoxTheme.danger)
                }
                Text("BẢO VỆ CHỐNG CAN THIỆP")
                    .font(.headline.weight(.black))
                    .tracking(1.4)
                    .foregroundStyle(NoxTheme.goldBright)
                Text(reason)
                    .font(.subheadline)
                    .foregroundStyle(NoxTheme.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)

                VStack(spacing: 8) {
                    Text("UID THIẾT BỊ (GỬI ADMIN ĐỂ CẤP QUYỀN)")
                        .font(.caption2.weight(.bold))
                        .tracking(1.0)
                        .foregroundStyle(NoxTheme.textMuted)
                    Text(deviceUID)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(NoxTheme.goldBright)
                        .multilineTextAlignment(.center)
                        .textSelection(.enabled)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .background(NoxTheme.cardDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(NoxTheme.borderGold, lineWidth: 1))

                    Button {
                        UIPasteboard.general.string = deviceUID
                        copiedUID = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { copiedUID = false }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: copiedUID ? "checkmark.circle.fill" : "doc.on.doc")
                            Text(copiedUID ? "Đã sao chép UID" : "Sao chép UID gửi Admin")
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(copiedUID ? NoxTheme.emerald : NoxTheme.gold)
                        .padding(.vertical, 6)
                    }
                }
                .padding(14)
                .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(NoxTheme.border, lineWidth: 1))
                .padding(.horizontal, 12)

                Button(action: onRetry) {
                    HStack(spacing: 8) {
                        if isChecking {
                            ProgressView().tint(Color(red: 0.06, green: 0.04, blue: 0.01)).scaleEffect(0.85)
                        }
                        Text(isChecking ? "Đang kiểm tra cấp quyền..." : "Kiểm tra lại / Đã được cấp quyền")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(Color(red: 0.06, green: 0.04, blue: 0.01))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(NoxTheme.goldGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .disabled(isChecking)
                .padding(.horizontal, 12)
                .padding(.top, 4)
            }
            .padding(22)
        }
    }
}

struct NoxKingRootView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var engine = NoxKingEngine()
    @State private var inputKey = ""

    init() {
        let ud = UserDefaults.standard
        if ud.string(forKey: "settings.language") == nil { ud.set("vi", forKey: "settings.language") }
        if ud.string(forKey: "language") == nil { ud.set("vi", forKey: "language") }
    }

    var body: some View {
        Group {
            if let threat = engine.securityBlockedReason {
                NoxSecurityLockView(
                    reason: threat,
                    deviceUID: engine.hardwareDeviceID,
                    isChecking: engine.isCheckingWhitelist
                ) {
                    engine.recheckSecurity()
                }
            } else if let manifest = engine.manifest {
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
                NoxLoginScreen(engine: engine, inputKey: $inputKey)
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                engine.recheckSecurity()
            }
        }
    }
}

private struct NoxLoginScreen: View {
    @ObservedObject var engine: NoxKingEngine
    @Binding var inputKey: String

    var body: some View {
        NavigationStack {
            ZStack {
                NoxTheme.canvasGradient.ignoresSafeArea()
                RadialGradient(colors: [NoxTheme.gold.opacity(0.20), Color.clear], center: .top, startRadius: 10, endRadius: 340)
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        Spacer(minLength: 36)

                        VStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 26)
                                    .fill(NoxTheme.cardElevated)
                                    .frame(width: 90, height: 90)
                                    .overlay(RoundedRectangle(cornerRadius: 26).stroke(NoxTheme.borderGold, lineWidth: 1.5))
                                    .shadow(color: NoxTheme.gold.opacity(0.28), radius: 18, y: 8)
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 40))
                                    .foregroundStyle(NoxTheme.goldGradient)
                            }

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
                                        Image(systemName: "sparkles").font(.subheadline.weight(.bold))
                                    }
                                    Text(engine.isLoading ? "Đang xác thực..." : "Kích hoạt ngay")
                                        .font(.body.weight(.bold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(NoxTheme.goldGradient, in: RoundedRectangle(cornerRadius: 16))
                                .foregroundStyle(.black)
                                .shadow(color: NoxTheme.gold.opacity(0.30), radius: 14, y: 6)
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
                        .overlay(RoundedRectangle(cornerRadius: 24).stroke(NoxTheme.borderGold, lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.45), radius: 20, y: 10)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
            .task {
                if !engine.licenseKey.isEmpty {
                    await engine.activateKey(engine.licenseKey)
                }
            }
        }
    }
}

private struct NoxPackageRowCard: View {
    let pkg: NoxServerPackage
    let isOn: Bool
    let isBusy: Bool
    let onToggle: () -> Void
    let onReapply: () -> Void

    var body: some View {
        let ftColor = NoxTheme.typeColor(pkg.fileType)
        let ftLabel = NoxTheme.typeLabel(pkg.fileType, fallback: pkg.fileTypeLabel)
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13)
                        .fill(isOn ? NoxTheme.goldSoft : NoxTheme.cardDeep)
                        .frame(width: 44, height: 44)
                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(isOn ? NoxTheme.borderGold : NoxTheme.border, lineWidth: 1))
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

                if isBusy {
                    ProgressView().tint(NoxTheme.gold)
                } else {
                    Toggle("", isOn: Binding(get: { isOn }, set: { _ in onToggle() }))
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
                    Button(action: onReapply) {
                        Label("Áp dụng lại", systemImage: "arrow.triangle.2.circlepath")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(NoxTheme.sky.opacity(0.14), in: Capsule())
                            .foregroundStyle(NoxTheme.sky)
                    }
                    .disabled(isBusy)
                }
            }
        }
        .padding(14)
        .background(isOn ? NoxTheme.cardElevated : NoxTheme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(isOn ? NoxTheme.borderGold : NoxTheme.border, lineWidth: 1))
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

    private var activeKeyType: String {
        (manifest.key.keyType ?? "vip").lowercased()
    }

    private var isVipKey: Bool {
        activeKeyType == "vip" || (manifest.key.keyTier ?? "").lowercased() == "vip"
    }

    private var scopedPatches: [NoxServerPackage] {
        if isVipKey { return manifest.patches }
        return manifest.patches.filter { ($0.fileType ?? "vip").lowercased() == activeKeyType }
    }

    private var hasMode1: Bool { scopedPatches.contains { $0.modeKey == "mode1" } }
    private var hasMode2: Bool { scopedPatches.contains { $0.modeKey == "mode2" } }
    private var showModeBar: Bool { hasMode1 && hasMode2 }

    private var effectiveMode: String {
        if hasMode1 && hasMode2 { return selectedMode }
        if hasMode2 && !hasMode1 { return "mode2" }
        return "mode1"
    }

    private var visibleCategories: [String] {
        var seen = Set<String>()
        var out: [String] = []
        for p in scopedPatches {
            if !p.category.isEmpty && seen.insert(p.category).inserted {
                out.append(p.category)
            }
        }
        return out
    }

    private var availableFileTypes: [String] {
        let order = ["tu_chien", "sinh_ton", "phong", "vip"]
        let present = Set(scopedPatches.map { ($0.fileType ?? "vip").lowercased() })
        return order.filter { present.contains($0) }
    }

    private var filtered: [NoxServerPackage] {
        scopedPatches.filter { pkg in
            let isOn = engine.appliedIDs.contains(pkg.id)
            let matchesStatus = statusFilter == "all" || (statusFilter == "on" && isOn) || (statusFilter == "off" && !isOn)
            let ft = (pkg.fileType ?? "vip").lowercased()
            let matchesFileType = !isVipKey || selectedFileType == "ALL" || ft == selectedFileType
            let matchesMode = !showModeBar || pkg.modeKey == effectiveMode
            return matchesMode &&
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
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 14) {
                        heroStatusCard
                        if showModeBar {
                            modeBar
                        }
                        if isVipKey && availableFileTypes.count > 1 {
                            fileTypeBar
                        }
                        searchBar
                        if visibleCategories.count > 1 {
                            categoryBar
                        }
                        statusHeader
                        packageList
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

    private var heroStatusCard: some View {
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
                Text(appState.exploitStatus.isSuccess ? "Hệ thống sẵn sàng · Đang bật \(engine.appliedIDs.count)/\(scopedPatches.count)" : "Sẵn sàng thực thi · \(scopedPatches.count) chức năng")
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
            }
        }
        .padding(15)
        .background(NoxTheme.cardElevated, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.borderGold, lineWidth: 1))
    }

    private var modeBar: some View {
        HStack(spacing: 6) {
            modePill(title: manifest.config.mode1Label, key: "mode1")
            modePill(title: manifest.config.mode2Label, key: "mode2")
        }
        .padding(5)
        .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(NoxTheme.border, lineWidth: 1))
    }

    private var fileTypeBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                fileTypeChip(label: "Tất cả dạng", value: "ALL", color: NoxTheme.gold)
                ForEach(availableFileTypes, id: \.self) { ft in
                    fileTypeChip(label: NoxTheme.typeLabel(ft), value: ft, color: NoxTheme.typeColor(ft))
                }
            }
        }
    }

    private var searchBar: some View {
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
    }

    private var categoryBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                categoryChip(label: "Tất cả", value: "ALL")
                ForEach(visibleCategories, id: \.self) { cat in
                    categoryChip(label: cat, value: cat)
                }
            }
        }
    }

    private var statusHeader: some View {
        HStack(spacing: 8) {
            Text(isVipKey ? "CHỨC NĂNG VIP (\(filtered.count))" : "\(NoxTheme.typeLabel(manifest.key.keyType, fallback: manifest.key.keyTypeLabel).uppercased()) (\(filtered.count))")
                .font(.caption.weight(.bold))
                .tracking(1.1)
                .foregroundStyle(NoxTheme.textMuted)
            Spacer()
            statusChip(label: "Tất cả", value: "all")
            statusChip(label: "Đang bật", value: "on")
            statusChip(label: "Đã tắt", value: "off")
        }
        .padding(.top, 2)
    }

    @ViewBuilder
    private var packageList: some View {
        if filtered.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "tray")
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
                NoxPackageRowCard(
                    pkg: pkg,
                    isOn: engine.appliedIDs.contains(pkg.id),
                    isBusy: engine.busyID == pkg.id,
                    onToggle: { Task { await engine.togglePackage(pkg, appState: appState) } },
                    onReapply: { Task { await engine.togglePackage(pkg, forceApply: true, appState: appState) } }
                )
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
                .background(active ? NoxTheme.gold : Color.clear, in: RoundedRectangle(cornerRadius: 12))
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
                                .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.border, lineWidth: 1))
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
                        membershipCard
                        keyCard
                        deviceCard
                        syncCard
                        if !manifest.config.supportChannels.isEmpty {
                            supportCard
                        }
                        logoutButton
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Hồ sơ")
        }
    }

    private var membershipCard: some View {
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
        .background(NoxTheme.cardElevated, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(NoxTheme.borderGold, lineWidth: 1.2))
    }

    private var keyCard: some View {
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
                    Text("Ngày hết hạn").font(.caption2).foregroundStyle(NoxTheme.textMuted)
                    Text(expiryDisplay.dateText).font(.subheadline.monospaced().weight(.semibold)).foregroundStyle(NoxTheme.textPrimary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Thời hạn còn lại").font(.caption2).foregroundStyle(NoxTheme.textMuted)
                    Text(expiryDisplay.remainingText).font(.subheadline.monospaced().weight(.bold)).foregroundStyle(NoxTheme.gold)
                }
            }
        }
        .padding(16)
        .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.border, lineWidth: 1))
    }

    private var deviceCard: some View {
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
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.border, lineWidth: 1))
    }

    private var syncCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ĐỒNG BỘ & BẢO MẬT")
                .font(.caption2.weight(.bold))
                .tracking(1.3)
                .foregroundStyle(NoxTheme.textMuted)
            profileRow("Phiên bản", "NOX KING v2.4 Luxury")
            profileRow("Bảo vệ", "AES-256-GCM · Anti-Debug")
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
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.border, lineWidth: 1))
    }

    private var supportCard: some View {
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
                                Text(ch.title).font(.subheadline.weight(.semibold)).foregroundStyle(NoxTheme.textPrimary)
                                Text(ch.subtitle).font(.caption).foregroundStyle(NoxTheme.textMuted)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right").font(.caption.weight(.bold)).foregroundStyle(NoxTheme.gold)
                        }
                        .padding(12)
                        .background(NoxTheme.cardDeep, in: RoundedRectangle(cornerRadius: 13))
                    }
                }
            }
        }
        .padding(16)
        .background(NoxTheme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(NoxTheme.border, lineWidth: 1))
    }

    private var logoutButton: some View {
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

    private func profileRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.footnote).foregroundStyle(NoxTheme.textMuted)
            Spacer()
            Text(value).font(.footnote.weight(.semibold)).foregroundStyle(NoxTheme.textPrimary).lineLimit(1)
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