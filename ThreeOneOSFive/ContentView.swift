import AudioToolbox
import CFNetwork
import CommonCrypto
import CryptoKit
import Darwin
import MachO
import Security
import SwiftUI
import UIKit

private enum _X0 {
    static let _k: UInt32 = 416423997
    @inline(__always) private static func _u(_ raw: [UInt8]) -> String {
        guard raw.count >= 4 else { return "" }
        let n = UInt32(raw[0]) | (UInt32(raw[1]) << 8) | (UInt32(raw[2]) << 16) | (UInt32(raw[3]) << 24)
        var st = _k ^ n
        if st == 0 { st = 0x9e3779b9 }
        var out = [UInt8]()
        out.reserveCapacity(raw.count - 4)
        for i in 0..<(raw.count - 4) {
            let step = UInt32(truncatingIfNeeded: i) &* 0x85ebca6b
            st = st &+ 0x9e3779b9
            st = st &+ step
            st ^= st << 13
            st ^= st >> 17
            st ^= st << 5
            let mask = UInt8(truncatingIfNeeded: st ^ (st >> 8) ^ (st >> 16) ^ (st >> 24))
            out.append(raw[i + 4] ^ mask)
        }
        return String(bytes: out, encoding: .utf8) ?? ""
    }
    static func _d(_ enc: [UInt8]) -> String { _u(enc) }
    static func _db(_ b64: String) -> String {
        guard let raw = Data(base64Encoded: b64) else { return "" }
        return _u([UInt8](raw))
    }
}

private final class _P01: NSObject, URLSessionDelegate, @unchecked Sendable {
    private static let _r: Set<String> = Set(_X0._db("6H2ayk3iQopRd2VXeoj+MEZfSYEeM2iMfURGZABDpokc4Y/QwKRZtBOgh80i2RrmPyM20/ODVX4FjTMs2oUaORzin9FwSOdJEvZIpaGksP369H0VSFpMTpQKcrZ2FiAen2EQJXHNFYZfWgtESnxsiN8y2jBsCmgKvdDc7SO7n+LQCy2mq+qjkUjtCCQcQE6guHXdomEc/szcCk7Nr29AovbGv8bGrE+M1osC7ttBuXncgJXRVkdv4IXqwjGWpoz9b2gv1flyb1tGizpTXuhtrEH631aTqn3ohyYtsiRy5muRip3mSgDXU9q8Wr/fSKi1n+KA4a57SVNFZRJ5DfQyJkgayYri+1Wy0G3hk0pq8k4/lOkhq+mmpylTh3OSO00qzXIvsXVkOftG5MMpFbq19z29XP9aBwfABlscPFpjEF77wo5u/t0cFgdrFhftULEhVCb20+EosTy1EPvvHnBTGstHyjSGZGJoM2yQQ1gLOunbdCueAYv8s1ZIV8tNtHy7uP4JMoJTa1yjDEctfUffM8IlaMrs6mffN8gOVJdHsDFoEDoOKTYx5GV+KZA3+aUFx1Pd4jQiFJb/rTCVcesPCTnwJ/QrFd6fctkQozZbFbNqom/kWgMK/VOPauFDKA5XT+SoEOQiaKhdRdUpYskyVzNv7s9JGP/3fcssijn2yPMelbJqeFJhnsN3fx9JJuKg6Lzq1prZ5GYmjemhVD5JxHOD492rWqjrO760BteGpBZ3RlfZQX6LlBZEBHLw5zif0RM4P4j5nhbtgt94LLJ8BKZgzsXTj/sDMUdywKZ10UmYBpiDsLijvDrQAaDMO2N4zV9SS1RKNez/vPA6MfOk3en4SqBpEKY/jn6HTN0lctqRCBFwDeI44eWUCla46IiPssHDh3TK3zgZOAg09wc0P6qhqmwWhLRYiUtLiBACSi4gb41t5qja2AWD7IBxUF94u9BJ6dlFFTYWR4IZPXbOlu3O0puc8s5kUvcBEt3bW7q62+41pu/iXa0ny0/Mz9qxyzJpRMbuCi2Kzw1/FYPS58Uxs2RPLJ+6KVmGrhbAvGRM1KgUWs1+2bu4gLR09YYolehdpN3HqxBteOrO/hjz+GtcbOP03tCfGvwvAk/fSzoU6bntGs7ONQ8n2dKDG82qrA4lc1qgCiE7VqfqNzMguAe1FXyAWQoCqyASoJAagLlPEFL6gaMIkGzrMEkYHGKXsWnaa4kP2ykRpob85Q/HjHDX25aErZJukd+a09d+bjVh9OYntpNundSEziiUu/CxSRUOnaqMM0hEKktJ3FsqSr+m777ozyCAh/8IJJZqTSsFQZmeF0lp1tobG13w/NBp75+pKHiskthKnSeIFY5eAdVbdrUQtqjzA4fXP1LBimleAd6nwkOzRg/U2XynsSgapdubPjSosH14apO6EgNKM10WfBwdOenk1Hfi01Blz94QIyiWLpg1fDPECdlj00YiUdijHVSBGh+HX05sUIn8khZCHzLiPXVSGCvvEDSLkFa6pnY3rK7GSf0IWyLmMSkbJeK7imUBg2/Mv1X+GNYhXC+Yid8CTg7s4FAUSTFHAWu3w+NRJogI/7lLtWgLxmCzyUsUZVu/HNg4/SgssfOEuDMP7vEahGPJKJsG6YV4OZIuQCQgbG0tIEBO6OiTQCHhYswZnmPvbc1YF3kAwgAM1GXs5Y7RXKja/aFbJoOmJQXrmm6bs9LoYyY+h1dgEAM4iDKccoqwmyjQRCO3F7XSKT9yBxcH9loRA+n/r0dyWbPr2S2sTBnYzw3lVt9gIBBZb+8IKWZSwefHxZM7GeLVbrvumOWkwSMnOAAwibeBtUTOw+a2/8anu+RHyan8YtMpm0bfdyyKo4H9YNAPc5cPe8fPx1VxoohYXjFOHvFDFE6WwvcNROlkTJjR4hLL2aXGcXjTqu4Ir8PRAkSvS/rclhrm2jgS1EfTqiud/1UPyKQIsVwjmJBjB39F5rUfcD4fNch+dalHrlYXCJK9JiDLzVTfWQD9TWoDKbA+tEWsgysJ1ftUHVUVvo3dVaL/4Py/piGpxENraaWPiK2+trhXX+2V3Sm4r9EQq4PLtHMmk9dxFxfNbQrikCpjA4Bs1BMO0l4bP1wDl11Zt1Ktv6B4ZRVNvEct3RmW5+symx8N1l7nviWC2XN247XHgz96jIvOd9NudjOwVda3+Z+SByTREwIDjmkSwyN1Gy7BNRNqtSsJjyOJaVrcgfOIizwnIEd172I19qcMgsDgtyepxDFnHEfpOBIQMNBnvYD220zGH5kHz7rHQwSQC5VcyAvAQFKVuDCIImqMAi4UMVQ3qOOx1IHh2tkojXQgDMsSU9i5Lzt/9WnkMcRA/qTFIIo/PXjVkzKsaoqkh4noRIjpcRCESW9PoRl94LymD34lgUQROY2p86snKtjyy2NpzRCd38jM2Bzy2ATAK0UU3coZnFGtjOR1wI0s/ULX2jT7OULqdzA73CDW9Mlr4yQEqiIxICAM1T1pSxBcT1yWWehcEWI+61aghiaypaAZkXOs4fLnrswT9rSFB3eMQR071ylExPo2Z9LCfa8Sm+bVOQjEIUJMLkHrxJtolH989cSdsPLDkSD/MuL2aR5Uj/lKMrsuSJawUDkHTf2BPgMbQELRQo5zmAADZs6wHh933qnHHUtlz3Yv/cgTZUDGAs1+ZMV2ipLBLde1pthsjp60FHhcHyxNl917ac9aQyn7fs5O8DmonwOIPiMcNg2olNBFJfl/0kgkG51e8jdKYlsnwkeNErp6ZxlLAPhDlWj16/MHVpcAk1uV2ULP/mMVdCyZaAFjZx32FDVgkSRW7H2GBTWp+4m2ZnLBvL2VuOJwiytxbO1xSfkMyFiWFN9SBXlaAMRCEig9gC2eQ2MNXJOA+D2ar6xswnaBh17LtlfQnPlYvuMwc4a6WuyjHSfbA867QP4+bJ+6+KQLKsJM9X1QipcnVXxXVDdJAiPhQUXL9OY0zEG+kSnSRjE7WqgQe7gZuDIMOyko3eWYYBFWupSwzy6Hh7bjeJRzaAWV+g58Q6J4oKkYfNicKWRZfPIkAmZJpmZPykT6C2DsnZVM1e+k+RBFYC0++6jWv/UtKNzG8mFEwxaoVDLltA5Jmr6tboy1AJvQEjq9rHKJfSmo9SlMH0hEeBUDFeiUqIgN30ouwIvKcvQYJc0nMp7tnXTOHr3/lJ+8xi3QJc6ooi7tbLNpfLyNZdHl9s4tRaPvayEUEUWmYgMHueEDtBY5ABninosHbdtHwu5zx6KC82cyBkaPu2jrbh4cMT2wGpxkLwwXY7Psop0jbPXy0TMyBRpq6nidYvv22TU1tDI/VQmPm8HmCeO6eKGE6xuXmJf0ziFBDCTAJep8MuJTEIPcbPE1Whef8ymycpMZz7wUxPNxCT9rUay1H3r82WGZitzDp3Yc/k8uidm5JmQ9cbAM4oG0g8egHgj6bPm/awnKkWRVrWzifbOi7FubVRBzNFGlJSLMF77R1FavOu1ZQpmIHGk5c/Y6Q61dD6zftQiUKNVgxWTFOG8jvKLkawYM6JX9Lkz3x89HTCZyriJsDvRMNOsa2xcWyWz/IHgAtMXgm36446EyWMhO1/RGtrwtt/Rr1Hz7kF5+0Nb2K2ixwtoQ3cmPd3afiNVvEGorZMv/bSod5p4JMDJZg7dYbGj+pluEDieyLZIGCE/r0R3BtDMmLbEtg1c1sdcy5ePiXkemadWEpYK6gVuAf4reDPpF7qcIPZ4sOau1VzjRZvimLmMcPkOV3KTxKMyZAVMtvLHsXOhF8K/gNPNE3pZdFSbxpcbVgmhVjfBgQagkfhQRiQB0/r5ZXGYhu9RFNEUROXX32wqHztN2WsRyB5MKZH6+H+4KHz3tNVZZjQjX95qrRUIZV3l6n0fj/jlRlPA4NFEIO7+zYIlyVdBx/vyX4eao2+5e1CJSVxwhBfR96b9T9X51NBP8S91gjxmUpELcsUHV5WPs6EusbNfUKrVN/nOrxwkNmHi0rBmYbzKFCCYrJT5ATd4zoG6sQoBbSBsG0N1wGr4XKXlm7ngM1cyrlHlqG2Z2ofz5JUK7RYuLO5HCrIXbIcWmXZsWufnuer02bdtbyaqSdJ6N5FSJiylXbyFXWPmsuENdKDiFnXdXom8TnPx4QNSF/mIpBih6qnbp8Vc3tUcpLv7gz58NJETt5z/Ha0watyhnkG8VuN4sNdeTU5RfrgT5WSy8k0hzmG2dyjpEFoWdC7Ax5/9o03mQ827svSuTyRIi0rptfDBFd2fcPVY3A6/vTN3SWLG2FPnVoGf4BVBkpNCPANrwzn/YuYQQAJZjSAbHkmDtb7V4wMgvwnlcYgzZV30r/147KaAeBW/pdpkmTEiG+v79izvZ/hu9Wn1bxZjysfzkT1plYr2YCKhKFoMC5j0TlL47i+LCvBUXL8gDBKx0hoyJjhlAgDNf4omAKRRFmRqBB/QSREG7mwOmTVXuTkzE2e74JH7wDF/hav7QRMhzB9IRon1jcBgameoPkLge2jd9jCkMW9JCggOzS7RmVFhYuL/3fFmbhDmq04drcQ1JOoh5ZLdWViHooKTItk3gEcjX0/2/J62Q8i/OnD2UEgJoCAKeFNcq8wrqjpJVgSgR1tgEVST3Zf5pfsvzXXj6RKR/vjsmdev4KZVHvkjbBfnZp1AjyTlN7AkfV6MWDGRKprV3d6baUxQwodyvxgWaaIEwYOsjtWBJjcihuxLAV4khzS+/18h3lIivsZ2OIm9L7q+/EtO4De3aENQfERZKSRKHEOdfs/c5NyAUqFL4eVzbr9Bwu54btTUWHI8aXgeOvOzgkOvm9opWvgr5Jh7LCHuZd0JFv8rIUR3CGT74279OghnVQ6d0nUI13is6dK6M0EeOb2WeDfpKqUnjAHoqUNqhVOFAITU92+S8ssngerNaeiekqa6CxejVfWOjSHQOHAIn9U6zIOLr/8w7f9SKal0sd1NVTy+0d88Q0QObPfaweGU/o1lm26FzfYMqQaC6CdxAGU/gZRUXJDU4QOHGzjKAIVg+YyCLRpeTeZZZU4BhST70iAa3TSYOc7y5OB0REukaUld8U/Y7gBuGCOsQXA85fv9s54EgvzjN7I6SObUWB1XJ3DlkW55OmiRbTelgFpBCy11lr2fWojv5snoHO85bIHi4pqWAMQ47OxTdOEt3kIygEkx8m3xlUlDdIpHc").split(separator: ",").map(String.init))
    private static let _b: [String] = _X0._db("xFPPWWqLamvLlnKyJCXCpJexBYnsLlKNiy+CGRU77HU/CE81HRTHZ4fVjQT58EfqwedVkKdakNHSSCYjPkWxf7kbo/ISA+55sAqH6ISrnkTzvTrpJVoxIp3gZDamkA9UJPPT+kWB34z4vjPjeJkPcNhx4SmwiLERNkKWsEzyf3MAFWJWV8vAp5kXponwPGb+lGWIPeRJZ8UlErdEHFTf7gPYvI6Ru4YMTD08OZlUl3/7R30JoI24vbcQFHGrVvRS3QrRJGu3jxkB").split(separator: ",").map(String.init)

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let trust = challenge.protectionSpace.serverTrust else {
            completionHandler(.performDefaultHandling, nil)
            return
        }
        let host = challenge.protectionSpace.host
        let policy = SecPolicyCreateSSL(true, host as CFString)
        SecTrustSetPolicies(trust, policy)
        var cfErr: CFError?
        guard SecTrustEvaluateWithError(trust, &cfErr) else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        guard let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate],
              chain.count >= 2 else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        var anchorOK = false
        for cert in chain {
            if let summary = SecCertificateCopySubjectSummary(cert) as String? {
                let low = summary.lowercased()
                if Self._b.contains(where: { !$0.isEmpty && low.contains($0) }) {
                    completionHandler(.cancelAuthenticationChallenge, nil)
                    return
                }
            }
            let der = SecCertificateCopyData(cert) as Data
            let fp16 = SHA256.hash(data: der).prefix(16).map { String(format: "%02x", $0) }.joined()
            if Self._r.contains(fp16) {
                anchorOK = true
            }
        }
        if anchorOK {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.cancelAuthenticationChallenge, nil)
        }
    }
}


struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        _W04()
            .environmentObject(appState)
    }
}

struct _V05: Codable, Identifiable {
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

struct _V06: Codable, Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let url: String
    let type: String
}

struct _V07: Codable, Identifiable {
    let id: String
    let title: String
    let summary: String
    let steps: [String]
    let videoUrl: String
}

struct _V08: Codable, Identifiable {
    let id: String
    let name: String
    let role: String
    let url: String
}

struct _V04: Codable {
    let serverName: String
    let appVersion: String
    let mode1Label: String
    let mode2Label: String
    let categories: [String]
    let supportChannels: [_V06]
    let guides: [_V07]
    let aboutCredits: [_V08]?
    let latestIpaVersion: String?
    let updateUrl: String?
    let updateMessage: String?
    let forceUpdate: Bool?
    let announcement: String?
}

struct _V03: Codable {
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
    let config: _V04
    let patches: [_V05]
    let secTs: Int?
    let secNonce: String?
    let secSig: String?
}



struct _V01: Codable {
    let algorithm: String
    let id: String
    let fileName: String
    let sha256: String
    let packagePassword: String?
    let encPackagePassword: String?
    let iv: String
    let tag: String
    let ciphertext: String
    let ephMode: Int?
    let ephSalt: String?
}

enum _K01 {
    private static let service = _X0._d([107, 149, 239, 57, 72, 111, 100, 39, 66, 92, 192, 133, 121, 112, 229, 107, 36, 134, 14, 169, 82, 192, 15, 4, 69, 48, 129, 51])
    private static let keyAccount = _X0._d([250, 125, 225, 204, 79, 242, 195, 141, 47, 216, 243, 146, 248, 249, 211, 41, 1, 111, 163, 197, 7, 62])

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
        _S01._c7()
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
        if let legacy = UserDefaults.standard.string(forKey: _X0._d([247, 160, 156, 159, 34, 138, 231, 195, 116, 27, 221, 202, 201, 15, 120])), !legacy.isEmpty {
            saveKey(legacy)
            return legacy
        }
        return ""
    }

    private static let uidAccount = _X0._d([97, 236, 176, 50, 219, 64, 245, 53, 239, 201, 133, 74, 75, 247, 149, 82, 32, 132, 139, 115, 225])
    private static let devSkAccount = _X0._d([30, 134, 12, 15, 159, 86, 241, 205, 171, 198, 100, 123, 52, 95, 199, 232, 142, 138, 74, 28, 93, 217, 79, 117, 32])
    private static var cachedUID: String?
    private static var cachedDevSK: Curve25519.Signing.PrivateKey?

    static func _du0() -> String {
        if let c = cachedUID, !c.isEmpty { return c }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: uidAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var out: AnyObject?
        if SecItemCopyMatching(query as CFDictionary, &out) == errSecSuccess,
           let data = out as? Data,
           let str = String(data: data, encoding: .utf8), !str.isEmpty {
            cachedUID = str
            return str
        }
        let seed = UIDevice.current.identifierForVendor?.uuidString ?? ("NOX-" + UUID().uuidString.uppercased())
        let seedData = Data(seed.utf8)
        var add: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: uidAccount,
            kSecValueData as String: seedData,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        SecItemDelete(add as CFDictionary)
        SecItemAdd(add as CFDictionary, nil)
        cachedUID = seed
        return seed
    }

    static func _dsk0() -> Curve25519.Signing.PrivateKey {
        if let sk = cachedDevSK { return sk }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: devSkAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var out: AnyObject?
        if SecItemCopyMatching(query as CFDictionary, &out) == errSecSuccess,
           let data = out as? Data,
           data.count == 32,
           let sk = try? Curve25519.Signing.PrivateKey(rawRepresentation: data) {
            cachedDevSK = sk
            return sk
        }
        let fresh = Curve25519.Signing.PrivateKey()
        let add: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: devSkAccount,
            kSecValueData as String: fresh.rawRepresentation,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        SecItemDelete(add as CFDictionary)
        SecItemAdd(add as CFDictionary, nil)
        cachedDevSK = fresh
        return fresh
    }

    static func _sd0(_ req: inout URLRequest, path: String, nonce: String, ts: String, uid: String) {
        let sk = _dsk0()
        let pkHex = sk.publicKey.rawRepresentation.map { String(format: "%02x", $0) }.joined()
        let msg = _X0._d([114, 39, 200, 117, 226, 237, 214, 124, 131, 251, 35, 151, 20, 45, 214]) + [nonce, ts, uid, path].joined(separator: "|")
        if let sig = try? sk.signature(for: Data(msg.utf8)) {
            let sigHex = sig.map { String(format: "%02x", $0) }.joined()
            req.setValue(pkHex, forHTTPHeaderField: _X0._d([32, 45, 26, 88, 16, 97, 183, 12, 112, 197, 161, 215, 82, 182, 119, 188]))
            req.setValue(sigHex, forHTTPHeaderField: _X0._d([199, 154, 50, 74, 32, 22, 32, 72, 225, 140, 217, 231, 56, 171, 46, 109, 19]))
        }
    }

    static func deleteKey() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: keyAccount
        ]
        SecItemDelete(query as CFDictionary)
        UserDefaults.standard.removeObject(forKey: _X0._d([143, 204, 6, 25, 67, 168, 188, 179, 167, 59, 216, 81, 147, 235, 211]))
    }
}

enum _S01 {
    private static var applied = false

    static func _c1() {
        guard !applied else { return }
        applied = true
        typealias PtraceType = @convention(c) (CInt, pid_t, UnsafeMutableRawPointer?, CInt) -> CInt
        if let handle = dlopen(nil, RTLD_NOW) {
            if let sym = dlsym(handle, _X0._d([38, 4, 215, 145, 216, 98, 175, 53, 214, 106])) {
                let fn = unsafeBitCast(sym, to: PtraceType.self)
                _ = fn(31, 0, nil, 0) // PT_DENY_ATTACH
            }
            dlclose(handle)
        }
    }

    static func _c2() -> Bool {
        _c1()
        var info = kinfo_proc()
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        var size = MemoryLayout<kinfo_proc>.stride
        let res = sysctl(&mib, UInt32(mib.count), &info, &size, nil, 0)
        if res == 0 && (info.kp_proc.p_flag & P_TRACED) != 0 {
            return true
        }
        return false
    }

    static func _c3() -> Bool {
        let blocked: [String] = [
            _X0._d([126, 142, 230, 165, 250, 130, 4, 70, 86]),
            _X0._d([135, 4, 217, 170, 14, 170, 120, 240, 166, 193, 207, 110, 31, 103, 175, 135, 200]),
            _X0._d([21, 60, 40, 158, 2, 42, 28, 81, 54, 52, 186]),
            _X0._d([128, 4, 70, 52, 114, 244, 234, 186, 219, 7, 178]),
            _X0._d([6, 170, 23, 207, 173, 2, 140, 165, 123, 199, 237]),
            _X0._d([202, 118, 143, 253, 129, 45, 236, 120, 239, 86, 14, 202, 27, 216, 60, 127]),
            _X0._d([69, 131, 191, 83, 45, 24, 96, 53, 163, 218, 89, 88]),
            _X0._d([133, 137, 86, 221, 9, 252, 58, 18, 76, 19, 219]),
            _X0._d([173, 19, 221, 10, 154, 24, 98, 70, 62, 206, 47, 16, 182, 240, 4, 15, 11]),
            _X0._d([60, 94, 137, 216, 115, 151, 6, 104, 118, 90, 191, 143, 152]),
            _X0._d([95, 3, 3, 211, 15, 77, 40, 180, 10, 33, 104, 79, 173, 242, 36]),
            _X0._d([157, 66, 195, 31, 73, 84, 104, 117, 95, 5, 116, 95, 45, 50, 255, 109, 38]),
            _X0._d([173, 231, 136, 84, 237, 154, 229, 127, 248, 74, 213]),
            _X0._d([90, 14, 34, 1, 31, 221, 18, 58, 248, 92, 157, 67, 212, 235, 242, 136, 223, 131, 225]),
            _X0._d([217, 195, 78, 74, 208, 77, 36, 140, 231, 29, 4, 19, 36, 79, 54, 117, 46, 239, 104]),
            _X0._d([34, 218, 97, 114, 154, 164, 255, 13, 253, 12, 255, 185, 73, 31, 212]),
            _X0._d([182, 8, 245, 175, 1, 233, 166, 61, 155, 206, 22, 162, 194]),
            _X0._d([22, 128, 93, 132, 105, 3, 99, 195, 204, 13, 100]),
            _X0._d([195, 38, 228, 46, 64, 245, 243, 6, 120, 224, 166, 236, 78, 44])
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

    static func _c4() -> Bool {
        guard let cfDict = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any] else {
            return false
        }
        if let httpEn = cfDict[_X0._d([231, 207, 90, 135, 80, 222, 75, 30, 141, 239, 5, 253, 68, 107])] as? Int, httpEn == 1,
           let host = cfDict[_X0._d([155, 158, 200, 17, 122, 50, 13, 20, 240, 105, 83, 234, 1])] as? String, !host.isEmpty { return true }
        if let httpsEn = cfDict[_X0._d([213, 154, 35, 216, 166, 42, 162, 175, 139, 163, 35, 27, 244, 86, 37])] as? Int, httpsEn == 1,
           let host = cfDict[_X0._d([218, 52, 220, 14, 54, 39, 30, 186, 236, 55, 212, 100, 40, 53])] as? String, !host.isEmpty { return true }
        if let socksEn = cfDict[_X0._d([7, 220, 229, 165, 115, 55, 70, 186, 129, 123, 153, 244, 229, 206, 40])] as? Int, socksEn == 1,
           let host = cfDict[_X0._d([208, 206, 30, 158, 241, 136, 209, 216, 20, 236, 162, 157, 107, 197])] as? String, !host.isEmpty { return true }
        if let pacEn = cfDict[_X0._d([94, 151, 99, 122, 133, 202, 223, 163, 143, 139, 27, 48, 179, 140, 217, 223, 94, 99, 153, 152, 241, 3, 92, 32, 187])] as? Int, pacEn == 1 { return true }
        return false
    }

    static func _c5() -> Bool {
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

    static func _c8Hard() -> String? {
        let fm = FileManager.default
        let badPaths: [String] = [
            _X0._d([203, 159, 246, 188, 186, 64, 214, 153, 24, 145, 172, 15, 160, 253, 221, 62, 223, 180, 209, 155, 5, 163, 191, 104, 165, 1, 203]),
            _X0._d([208, 97, 89, 190, 210, 123, 152, 226, 159, 53, 75, 160, 207, 250, 105, 98, 245, 251, 28, 48, 109, 199, 2, 27, 194, 162, 159, 2, 237, 31, 255, 250, 210, 42]),
            _X0._d([18, 226, 29, 242, 86, 20, 254, 37, 85, 111, 197, 89, 11, 131, 74, 184, 145, 120, 64, 135, 249, 148, 44, 120, 12, 144, 127]),
            _X0._d([251, 115, 139, 193, 108, 233, 109, 186, 4, 45, 160, 116, 243, 246, 191, 24, 109, 185, 233, 67, 78, 226, 4, 138, 85, 31, 23]),
            _X0._d([167, 153, 227, 20, 239, 44, 111, 139, 69, 76, 42]),
            _X0._d([241, 187, 68, 110, 96, 213, 113, 178, 179, 248, 189, 62, 63, 223, 23, 64, 113, 93, 127, 50, 118, 237, 135, 98, 211, 112])
        ]
        for bp in badPaths where !bp.isEmpty {
            if fm.fileExists(atPath: bp) {
                return "Phát hiện thiết bị Jailbreak hoặc công cụ đọc tệp không được phép (chặn tuyệt đối trên mọi thiết bị)."
            }
        }
        let hardTokens: [String] = _X0._db("E4WFXn1oXQcHTAT1nimRG01CrfT9DcPWahEZuv+lJwGHoHMYEkF6f2DvoyQ/BKjx1Ltzqih9TP3+k1lYAIx/krUUpJj+OR9Yvv4lSnCTDv2LB1/XXlFMgKlZNLilPhRBdlBizwRb4kzRLMSozNfkE6B9HpAvJZlFt4H/HxBs7UibCK7T0mrfSII78hIN5R7Bi2WQEinoHCRRB4X/IRHBRJmi7ZHAR/t7xy032GAGwiuvBqpxQbxJHrPb3XZh2UaTaM6k3/m+b1QBHeeRUx4UwnuIL9te2UHqSrVJ6Dq6joYoSlEYf9AN8GhM1wkpME91i2VnMNLAHP5yCarbGfP1EH4gg1ZMZ8cD3x81baOtQS5AAqjOYQY63V0FAQYWg9+k7ptmJuz6R0r9f6iGseQfafDKkke4avChV2xUoAx/ewshYhP5aY3fMtyFX+lx/pZ67m9BTrBm5T/4pzAxks3cyxtaaPL5omKtkjhU8WNgjS4BfiRz5ydxFCs=").split(separator: ",").map(String.init)
        let selfBid = (Bundle.main.bundleIdentifier ?? "").lowercased()
        let apps = installedAppInfo()
        for (rawBid, info) in apps {
            let bid = rawBid.lowercased()
            if bid == selfBid || bid == "com.apple.mobile.mobilehousearrest" { continue }
            let name = ((info["name"] as? String) ?? "").lowercased()
            for tok in hardTokens where !tok.isEmpty {
                if bid.contains(tok) || name.contains(tok) {
                    return "Phát hiện ứng dụng hỗ trợ đọc/trích xuất tệp hoặc Jailbreak (\(rawBid)). Vui lòng gỡ bỏ trước khi dùng NOX KING."
                }
            }
        }
        return nil
    }

    static func _c8Vpn() -> String? {
        let vpnTokens: [String] = _X0._db("wP7aIi38dd8yx6BOJpv4HsaoAVpn952HmTmwgQGL9EhxIvwHPeQ/y+r9+iyTWA9c").split(separator: ",").map(String.init)
        let apps = installedAppInfo()
        for (rawBid, info) in apps {
            let bid = rawBid.lowercased()
            let name = ((info["name"] as? String) ?? "").lowercased()
            for tok in vpnTokens where !tok.isEmpty {
                if bid.contains(tok) || name.contains(tok) {
                    return "Phát hiện ứng dụng Proxy/VPN (\(rawBid)). Vui lòng tắt/gỡ bỏ hoặc xin cấp quyền Whitelist UID."
                }
            }
        }
        return nil
    }

    static func _c9Container() -> Bool {
        let env = ProcessInfo.processInfo.environment
        if let dyld = env[_X0._d([32, 217, 180, 77, 14, 42, 32, 48, 240, 135, 25, 77, 12, 199, 36, 215, 210, 206, 50, 38, 195, 174, 27, 87, 185])], !dyld.isEmpty {
            return true
        }
        for (k, _) in env {
            let lk = k.lowercased()
            if lk.contains(_X0._d([196, 56, 13, 98, 158, 17, 28, 26, 5, 139, 217, 104, 245, 108, 56, 218, 72])) || lk == _X0._d([100, 196, 49, 161, 27, 31, 93, 252, 144, 85, 47, 5, 54, 144, 141, 70]) {
                return true
            }
        }
        let bPath = Bundle.main.bundlePath.lowercased()
        if bPath.contains(_X0._d([91, 14, 172, 179, 76, 43, 90, 109, 65, 226, 117, 151, 204, 173, 107, 206, 171])) {
            return true
        }
        return false
    }

    static func _cHard() -> String? {
        if _c9Container() {
            return "Phát hiện môi trường chạy ảo / chèn thư viện bất hợp pháp (LiveContainer / DYLD). Chặn tuyệt đối trên mọi thiết bị."
        }
        if _c2() {
            return "Phát hiện trình gỡ lỗi (Debugger) đang gắn vào ứng dụng."
        }
        if _c3() {
            return "Phát hiện công cụ can thiệp / Hook / Crack / Jailbreak trong bộ nhớ."
        }
        if _c5() {
            return "Phát hiện dịch vụ phân tích bộ nhớ bất thường."
        }
        if let appThreat = _c8Hard() {
            return appThreat
        }
        return nil
    }

    static func _cSoft() -> String? {
        if _c4() {
            return "Phát hiện Proxy / công cụ bắt gói tin mạng đang bật. Vui lòng tắt Proxy hoặc xin cấp quyền Whitelist UID."
        }
        if let vpnThreat = _c8Vpn() {
            return vpnThreat
        }
        return nil
    }

    static func _c6() -> String? {
        if let hard = _cHard() { return hard }
        if let soft = _cSoft() { return soft }
        return nil
    }

    static func _c7() {
        let fm = FileManager.default
        if let appSup = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let legacyVault = appSup.appendingPathComponent(_X0._d([194, 199, 110, 50, 248, 179, 0, 195, 88, 131, 73, 0, 64, 36, 129, 177]), isDirectory: true)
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

private enum _D01 {
    private static let magic = Data([0x4e,0x4f,0x58,0x4b,0x49,0x4e,0x47,0x50,0x41,0x54,0x43,0x48,0x00])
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
            throw NSError(domain: "_nk", code: 415, userInfo: [NSLocalizedDescriptionKey: "Gói NOX KING thiếu manifest.json hợp lệ."])
        }

        let name = (json["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Gói NOX KING"
        let bundles = (json["bundleIdentifiers"] as? [String]) ?? (json["bundleIds"] as? [String]) ?? []
        guard !bundles.isEmpty else {
            throw NSError(domain: "_nk", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói NOX KING chưa khai báo Bundle ID ứng dụng đích."])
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
            throw NSError(domain: "_nk", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói NOX KING không chứa tệp áp dụng hợp lệ."])
        }

        let stableSeed = Data((_X0._d([106, 214, 78, 135, 57, 38, 211, 95, 136, 53, 226, 249, 18, 237, 126, 205]) + ((json["packageID"] as? String) ?? (json["id"] as? String) ?? name)).utf8)
        let hash = Array(SHA256.hash(data: stableSeed))
        let uuidBytes: uuid_t = (hash[0], hash[1], hash[2], hash[3], hash[4], hash[5], (hash[6] & 0x0f) | 0x40, hash[7], (hash[8] & 0x3f) | 0x80, hash[9], hash[10], hash[11], hash[12], hash[13], hash[14], hash[15])
        return PatchProject(
            id: UUID(uuid: uuidBytes),
            name: name,
            author: "NOX KING",
            isPrivate: true,
            createdAt: Date(),
            updatedAt: Date(),
            bundleIdentifiers: bundles,
            directories: dirs,
            rules: rules
        )
    }

    private static func decodeFlexible(_ data: Data, password: String?) throws -> PatchProject {
        guard data.count > magic.count, data.prefix(magic.count) == magic else {
            throw NSError(domain: "_nk", code: 415, userInfo: [NSLocalizedDescriptionKey: "Tệp gói NOX KING không đúng định dạng."])
        }
        let env = try PropertyListDecoder().decode(FlexEnvelope.self, from: Data(data.dropFirst(magic.count)))
        let contentKey: Data
        if env.isPasswordProtected {
            guard let pw = password, !pw.isEmpty,
                  let salt = env.kdfSalt,
                  let iterations = env.kdfIterations,
                  let wrapped = env.wrappedContentKey else {
                throw NSError(domain: "_nk", code: 401, userInfo: [NSLocalizedDescriptionKey: "Gói NOX KING yêu cầu mật khẩu."])
            }
            let wrappingKey = try derivePBKDF2(password: pw, salt: salt, iterations: iterations)
            var keyVersions = [env.keyAADVersion ?? env.schemaVersion, env.schemaVersion]
            keyVersions.append(contentsOf: Array((1...12).reversed()))
            var triedKeyVers = Set<Int>()
            var openedKey: Data?
            for v in keyVersions where triedKeyVers.insert(v).inserted {
                let aad = Data((_X0._d([222, 132, 133, 7, 100, 69, 140, 79, 181, 161, 186, 169, 227, 110, 116, 121, 32, 75]) + String(v) + _X0._d([236, 44, 22, 155, 254, 235, 95, 195, 82]) + env.packageID.uuidString).utf8)
                if let k = try? openGCM(wrapped, key: wrappingKey, aad: aad) {
                    openedKey = k
                    break
                }
            }
            guard let k = openedKey else {
                throw NSError(domain: "_nk", code: 403, userInfo: [NSLocalizedDescriptionKey: "Sai mật khẩu hoặc không mở được khoá gói NOX KING."])
            }
            contentKey = k
        } else {
            guard let pub = env.publicContentKey, pub.count == 32 else {
                throw NSError(domain: "_nk", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói NOX KING thiếu khoá xác thực."])
            }
            contentKey = pub
        }

        var payloadVersions = [env.schemaVersion]
        payloadVersions.append(contentsOf: Array((1...12).reversed()))
        var triedPayloadVers = Set<Int>()
        var plainPayload: Data?
        for v in payloadVersions where triedPayloadVers.insert(v).inserted {
            let aad = Data((_X0._d([97, 213, 26, 39, 73, 106, 140, 102, 226, 228, 89, 40, 150, 109, 155, 24, 120, 208]) + String(v) + _X0._d([243, 213, 68, 226, 41, 16, 48, 170, 164, 122, 87, 253, 197]) + env.packageID.uuidString).utf8)
            if let p = try? openGCM(env.encryptedPayload, key: contentKey, aad: aad) {
                plainPayload = p
                break
            }
        }
        guard let plainPayload else {
            throw NSError(domain: "_nk", code: 422, userInfo: [NSLocalizedDescriptionKey: "Không giải mã được nội dung gói NOX KING."])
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
            isPrivate: true,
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
            throw NSError(domain: "_nk", code: 500, userInfo: [NSLocalizedDescriptionKey: "Lỗi giải mã gói NOX KING."])
        }
        return out
    }
}

enum _B01 {
    private static let projectMapKey = _X0._d([103, 73, 129, 128, 90, 227, 55, 106, 249, 204, 205, 199, 223, 162, 35, 247, 20, 166, 234, 176, 49, 178])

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
            let project = try _D01.decodeProject(data, password: password)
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
                let project = try _D01.decodeProject(data, password: password)
                targetProjectID = project.id
            }
            guard let projectID = targetProjectID,
                  let receipt = DevicePatchService.latestReceipt(projectID: projectID) else {
                return
            }
            try DevicePatchService.restore(receipt: receipt, allowChangedTargets: true)
        }.value
    }

    static func _er0() {
        let map = loadProjectMap()
        guard !map.isEmpty else { return }
        Task.detached(priority: .userInitiated) {
            for (_, raw) in map {
                if let uuid = UUID(uuidString: raw),
                   let receipt = DevicePatchService.latestReceipt(projectID: uuid) {
                    try? DevicePatchService.restore(receipt: receipt, allowChangedTargets: true)
                }
            }
        }
    }
}

enum _T01: Equatable {
    case loading, enabled, disabled, error
}

struct _T02: Equatable {
    let id = UUID()
    let kind: _T01
    let title: String
    let message: String
}

@MainActor
final class _E01: ObservableObject {
    private static let _encHost: [UInt8] = [59, 199, 215, 10, 59, 118, 143, 189, 212, 13, 92, 123, 250, 57, 127, 33, 215, 88, 173, 130, 43, 232, 223, 194, 75, 213, 199, 57, 238, 71, 46]
    private static let _encSig: [UInt8] = [68, 96, 228, 208, 28, 235, 76, 44, 249, 101, 44, 54, 123, 30, 201, 30, 217, 200, 12, 68, 225, 194, 32, 234, 15, 213, 80, 164, 44, 232, 54, 226, 137, 114, 118, 106, 13, 178, 192, 3, 178, 89, 15, 3, 61, 45, 210, 89, 77, 231, 28, 185, 112, 108, 48, 201, 210, 133, 5, 95, 95, 93, 144, 171, 201, 251, 124, 77]

    private static func _dh0() -> String { _X0._d(_encHost) }
    private static func _dk0() -> String { _X0._d(_encSig) }
    private let _ss0: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.connectionProxyDictionary = [:]
        cfg.urlCache = nil
        cfg.httpShouldSetCookies = false
        cfg.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        cfg.timeoutIntervalForRequest = 25
        return URLSession(configuration: cfg, delegate: _P01(), delegateQueue: nil)
    }()
    @Published var _sb0: String?
    @Published var _w0 = false
    static let ipaVersion = "3.3"
    @Published var _w1 = false
    @Published var sessionLogs: [_L01] = []

    func appendLog(_ text: String, kind: String = "info") {
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm"
        let item = _L01(time: fmt.string(from: Date()), text: text, kind: kind)
        DispatchQueue.main.async {
            self.sessionLogs.insert(item, at: 0)
            if self.sessionLogs.count > 20 { self.sessionLogs.removeLast() }
        }
    }

    func clearLogs() {
        sessionLogs = []
    }

    func disableAllApplied(appState: AppState) async {
        guard let currentManifest = manifest else { return }
        let activeList = currentManifest.patches.filter { appliedIDs.contains($0.id) }
        if activeList.isEmpty {
            showTopToast(kind: .disabled, title: "Đang ở trạng thái gốc", message: "Không có chức năng nào đang bật", autoDismiss: 2.2)
            return
        }
        for pkg in activeList {
            await togglePackage(pkg, forceApply: false, appState: appState)
        }
        appendLog("Khôi phục gốc — tắt \(activeList.count) chức năng", kind: "warn")
    }

    init() {
        _S01._c1()
        _S01._c7()
        self._k0 = _K01.loadKey()
        if let hard = _S01._cHard() {
            self._sb0 = hard
            _B01._er0()
            Task { @MainActor [weak self] in
                await self?._ra0(hard, hard: true)
            }
        } else if let soft = _S01._cSoft() {
            self._sb0 = soft
            Task { @MainActor [weak self] in
                await self?._vw0()
                guard let self else { return }
                if !self._w0 {
                    _B01._er0()
                    await self._ra0(soft, hard: false)
                } else if !self._k0.isEmpty {
                    let saved = self._k0
                    await self._ak0(saved)
                }
            }
        } else if !self._k0.isEmpty {
            let saved = self._k0
            Task { @MainActor [weak self] in
                await self?._ak0(saved)
            }
        }
        _sw0()
    }

    private var watchdogTask: Task<Void, Never>?

    private func _sw0() {
        watchdogTask?.cancel()
        watchdogTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 20_000_000_000)
                guard !Task.isCancelled, let self else { break }
                if let hard = _S01._cHard() {
                    if self._sb0 != hard {
                        self._sb0 = hard
                        self.manifest = nil
                        self.appliedIDs = []
                        _B01._er0()
                        URLCache.shared.removeAllCachedResponses()
                        await self._ra0(hard, hard: true)
                    }
                }
            }
        }
    }

    func _et0() -> String? {
        if let hard = _S01._cHard() { return hard }
        if _w0 { return nil }
        return _S01._cSoft()
    }

    func _vw0() async {
        guard let url = URL(string: serverBaseURL + _X0._d([153, 124, 130, 56, 228, 83, 217, 183, 59, 225, 215, 89, 203, 160, 81, 67, 69, 161, 146, 57, 41, 29, 106, 156, 57, 94, 51, 40, 183, 130, 232])) else { return }
        _w1 = true
        defer { _w1 = false }
        do {
            let reqNonce = makeNonce()
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 12
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.setValue(reqNonce, forHTTPHeaderField: _X0._d([227, 249, 170, 198, 197, 59, 45, 44, 239, 172, 127, 5, 116, 219, 42]))
            req.setValue(String(Int(Date().timeIntervalSince1970)), forHTTPHeaderField: _X0._d([250, 206, 56, 236, 127, 171, 19, 69, 115, 206, 110, 214]))
            req.setValue(Self.ipaVersion, forHTTPHeaderField: _X0._d([45, 16, 224, 92, 198, 193, 203, 134, 94, 8, 161, 193, 212, 253, 89, 19, 122, 77, 248, 195, 155]))
            req.httpBody = try JSONEncoder().encode(["deviceId": _h0])
            let (data, response) = try await _ss0.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return }
            guard let jObj = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
            let pubHex = Self._dk0().trimmingCharacters(in: .whitespacesAndNewlines)
            let pubData = Data(hexString: pubHex)
            guard pubData.count == 32,
                  let pubKey = try? Curve25519.Signing.PublicKey(rawRepresentation: pubData),
                  let ts = jObj[_X0._d([131, 106, 73, 12, 7, 170, 146, 55, 112])] as? Int,
                  let rNonce = jObj[_X0._d([34, 82, 131, 139, 133, 14, 235, 218, 81, 23, 6, 153])] as? String,
                  let devUid = jObj[_X0._d([153, 56, 145, 205, 105, 223, 75, 48, 250, 86, 135, 129])] as? String,
                  let isWl = jObj[_X0._d([16, 108, 99, 107, 100, 132, 3, 255, 118, 48, 112, 116, 129, 89, 207])] as? Bool,
                  !reqNonce.isEmpty,
                  rNonce == reqNonce,
                  abs(Int(Date().timeIntervalSince1970) - ts) <= 300,
                  let sigHex = jObj[_X0._d([74, 34, 169, 99, 133, 192, 21, 61, 160, 90])] as? String,
                  sigHex.count == 128 else {
                return
            }
            let sigData = Data(hexString: sigHex)
            guard sigData.count == 64 else { return }
            let msg = [_X0._d([78, 152, 8, 44, 118, 114, 247, 120, 151, 246, 135, 179, 179]), rNonce, String(ts), devUid, isWl ? "1" : "0"].joined(separator: "|")
            guard pubKey.isValidSignature(sigData, for: Data(msg.utf8)) else { return }
            if isWl {
                self._w0 = true
                self._sb0 = _S01._cHard()
            } else {
                self._w0 = false
                self._sb0 = _S01._c6()
            }
        } catch {
        }
    }

    func _rs0() {
        _S01._c7()
        if let hard = _S01._cHard() {
            self._sb0 = hard
            self.manifest = nil
            self.appliedIDs = []
            _B01._er0()
            Task { @MainActor [weak self] in
                await self?._ra0(hard, hard: true)
            }
            return
        }
        if _w0 {
            self._sb0 = nil
            return
        }
        let soft = _S01._cSoft()
        self._sb0 = soft
        if let soft {
            Task { @MainActor [weak self] in
                await self?._vw0()
                guard let self else { return }
                if !self._w0 {
                    self.manifest = nil
                    self.appliedIDs = []
                    _B01._er0()
                    await self._ra0(soft, hard: false)
                }
            }
        }
    }

    private func _ra0(_ reason: String, hard: Bool = false) async {
        let alertPath = _X0._d([200, 158, 153, 132, 83, 153, 48, 12, 202, 70, 65, 162, 20, 50, 48, 222, 19, 52, 54, 103, 8, 34, 23, 92, 35, 10, 167, 121, 98, 139])
        guard let url = URL(string: serverBaseURL + alertPath) else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 8
        let reqNonce = makeNonce()
        let tsStr = String(Int(Date().timeIntervalSince1970))
        let uid = _h0
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(reqNonce, forHTTPHeaderField: _X0._d([37, 40, 226, 56, 118, 226, 207, 170, 104, 26, 61, 47, 194, 202, 53]))
        req.setValue(tsStr, forHTTPHeaderField: _X0._d([144, 147, 14, 40, 81, 213, 156, 140, 177, 185, 236, 222]))
        req.setValue(Self.ipaVersion, forHTTPHeaderField: _X0._d([150, 179, 134, 109, 8, 166, 191, 183, 164, 239, 2, 218, 234, 29, 240, 76, 174, 36, 234, 27, 155]))
        _K01._sd0(&req, path: alertPath, nonce: reqNonce, ts: tsStr, uid: uid)
        let payload: [String: Any] = [
            "code": self._k0,
            "deviceId": uid,
            "reason": reason,
            "hard": hard
        ]
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        _ = try? await _ss0.data(for: req)
    }

    private func makeNonce() -> String {
        UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
    }

    private func _vs0(_ decoded: _V03, expectedNonce: String) -> Bool {
        let pubHex = Self._dk0().trimmingCharacters(in: .whitespacesAndNewlines)
        let pubData = Data(hexString: pubHex)
        guard pubData.count == 32,
              let pubKey = try? Curve25519.Signing.PublicKey(rawRepresentation: pubData),
              let ts = decoded.secTs,
              let rNonce = decoded.secNonce,
              !expectedNonce.isEmpty,
              rNonce == expectedNonce,
              let sigHex = decoded.secSig,
              sigHex.count == 128 else {
            return false
        }
        let sigData = Data(hexString: sigHex)
        guard sigData.count == 64 else { return false }
        let now = Int(Date().timeIntervalSince1970)
        guard abs(now - ts) <= 300 else { return false }
        let patchJoin = decoded.patches.map { $0.id + ":" + $0.sha256.lowercased() }.joined(separator: ",")
        let patchDigest = SHA256.hash(data: Data(patchJoin.utf8)).map { String(format: "%02x", $0) }.joined()
        let msg = [
            _X0._d([204, 206, 63, 130, 134, 146, 2, 27, 247, 192]),
            rNonce,
            String(ts),
            decoded.key.code,
            decoded.key.keyTier ?? (decoded.key.keyType == "vip" ? "vip" : "thuong"),
            decoded.key.keyType ?? "vip",
            decoded.key.deviceId ?? "",
            decoded.key.expiresAt ?? "",
            String(decoded.patches.count),
            patchDigest
        ].joined(separator: "|")
        return pubKey.isValidSignature(sigData, for: Data(msg.utf8))
    }
    @Published var topToast: _T02?
    private var toastDismissTask: Task<Void, Never>?

    func showTopToast(kind: _T01, title: String, message: String, autoDismiss: Double? = 3.2) {
        toastDismissTask?.cancel()
        let item = _T02(kind: kind, title: title, message: message)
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

    var serverBaseURL: String { Self._dh0() }
    @Published var _k0: String = ""
    @Published var manifest: _V03?
    @Published var appliedIDs: Set<String> = []
    @Published var busyID: String?
    @Published var isLoading = false
    @Published var statusText: String = ""

    func updateServerURL(_ raw: String) {}

    var _h0: String {
        _K01._du0()
    }



    func _ak0(_ rawKey: String) async {
        if let threat = _et0() {
            _sb0 = threat
            statusText = threat
            return
        }
        let trimmed = rawKey.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !trimmed.isEmpty else {
            statusText = "Vui lòng nhập Key kích hoạt."
            return
        }
        let actPath = _X0._d([58, 62, 147, 108, 74, 243, 16, 241, 4, 29, 79, 158, 196, 32, 144, 12, 249, 192, 110, 90, 41, 94, 187, 30])
        guard let url = URL(string: serverBaseURL + actPath) else {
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
            let tsStr = String(Int(Date().timeIntervalSince1970))
            let uid = _h0
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.setValue(reqNonce, forHTTPHeaderField: _X0._d([160, 130, 250, 140, 117, 167, 54, 201, 10, 197, 131, 180, 169, 248, 51]))
            req.setValue(tsStr, forHTTPHeaderField: _X0._d([55, 170, 154, 132, 60, 67, 229, 153, 21, 189, 237, 64]))
            req.setValue(Self.ipaVersion, forHTTPHeaderField: _X0._d([102, 84, 166, 178, 199, 163, 85, 61, 253, 207, 228, 248, 203, 52, 143, 213, 195, 213, 34, 234, 115]))
            _K01._sd0(&req, path: actPath, nonce: reqNonce, ts: tsStr, uid: uid)
            let body: [String: String] = [
                "key": trimmed,
                "deviceName": AppInfo.hardwareDisplayName,
                "deviceSystem": "iOS \(AppInfo.osVersion)",
                "deviceId": uid,
                "ipaVersion": Self.ipaVersion
            ]
            req.httpBody = try JSONEncoder().encode(body)

            let (data, response) = try await _ss0.data(for: req)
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
                    if (msgObj["banned"] as? Bool) == true {
                        _sb0 = msg
                    }
                } else {
                    statusText = "Key không hợp lệ, đã hết hạn hoặc đang khoá ở máy khác (HTTP \(statusCode))."
                }
                return
            }

            let decoded = try JSONDecoder().decode(_V03.self, from: data)
            guard _vs0(decoded, expectedNonce: reqNonce) else {
                statusText = "Xác thực chữ ký máy chủ thất bại — từ chối phiên không hợp lệ."
                return
            }
            self._k0 = decoded.key.code
            self.manifest = decoded
            self.appliedIDs = Set(decoded.key.appliedPatchIds)
            _K01.saveKey(decoded.key.code)
            appendLog("Kích hoạt NOX KING · \(decoded.patches.count) chức năng", kind: "ok")
        } catch {
            statusText = "Không thể kết nối máy chủ. Vui lòng kiểm tra mạng và thử lại."
        }
    }

    func _lk0() {
        _K01.deleteKey()
        UserDefaults.standard.removeObject(forKey: _X0._d([19, 99, 195, 103, 36, 7, 255, 14, 181, 3, 215, 20, 133, 6, 12]))
        _k0 = ""
        manifest = nil
        appliedIDs = []
        statusText = ""
    }

    @Published var statusIsError = false
    @Published var passwordPromptPackage: _V05?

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

    func togglePackage(_ pkg: _V05, password: String? = nil, forceApply: Bool = false, appState: AppState) async {
        if let threat = _et0() {
            _sb0 = threat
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
                let fetched = try await _fdr0(pkg, manifest: &currentManifest)
                let effectivePassword = (password?.isEmpty == false) ? password : fetched.packagePassword
                try await _B01.applyPackage(packageID: pkg.id, data: fetched.data, password: effectivePassword)
                appliedIDs.insert(pkg.id)
                statusIsError = false
                showTopToast(kind: .enabled, title: "Đã bật thành công", message: pkg.name, autoDismiss: 3.0)
                appendLog("Bật \(pkg.name) (\(pkg.targetAppName))", kind: "ok")
            } else {
                let cached = try? await _fdr0(pkg, manifest: &currentManifest)
                let effectivePassword = (password?.isEmpty == false) ? password : cached?.packagePassword
                try await _B01.restorePackage(packageID: pkg.id, data: cached?.data, password: effectivePassword)
                appliedIDs.remove(pkg.id)
                statusIsError = false
                showTopToast(kind: .disabled, title: "Đã tắt & khôi phục gốc", message: pkg.name, autoDismiss: 3.0)
                appendLog("Tắt & khôi phục \(pkg.name)", kind: "warn")
            }
            try? await _sp0(manifest: currentManifest, patchId: pkg.id, applied: enable)
        } catch let nsErr as NSError where nsErr.domain == "_nk" && nsErr.code == 401 {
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

    private func _fdr0(
        _ pkg: _V05,
        manifest: inout _V03
    ) async throws -> (data: Data, packagePassword: String?) {
        do {
            return try await _fd0(pkg, manifest: manifest)
        } catch {
            let nsErr = error as NSError
            let shouldRefresh = nsErr.code == 401 || nsErr.code == 403 || (error is CryptoKitError)
            if shouldRefresh {
                await _ak0(manifest.key.code)
                if let refreshed = self.manifest {
                    manifest = refreshed
                    return try await _fd0(pkg, manifest: refreshed)
                }
            }
            throw error
        }
    }

    private func _fd0(
        _ pkg: _V05,
        manifest: _V03
    ) async throws -> (data: Data, packagePassword: String?) {
        if let threat = _et0() {
            throw NSError(domain: "_nk", code: 403, userInfo: [NSLocalizedDescriptionKey: threat])
        }
        if let token = manifest.clientToken,
           let hexKey = manifest.vaultKey {
            let reqNonce = String((UUID().uuidString + UUID().uuidString).replacingOccurrences(of: "-", with: "").prefix(32)).lowercased()
            let vaultPath = _X0._d([161, 66, 119, 39, 48, 18, 0, 6, 153, 161, 137, 60, 145, 215, 231, 197, 9, 42, 242, 142, 120, 26]) + pkg.id
            let baseVaultStr = serverBaseURL + vaultPath + "?eph=2&rn=" + reqNonce + "&v=" + Self.ipaVersion
            guard let vaultURL = URL(string: baseVaultStr) ?? pkg.encryptedUrl.flatMap(URL.init(string:)) else {
                throw NSError(domain: "_nk", code: 400, userInfo: [NSLocalizedDescriptionKey: "Không thể tải gói dữ liệu."])
            }
            let tsStr = String(Int(Date().timeIntervalSince1970))
            let boundUid = manifest.key.deviceId ?? _h0
            var req = URLRequest(url: vaultURL)
            req.timeoutInterval = 30
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.setValue(reqNonce, forHTTPHeaderField: _X0._d([223, 59, 213, 191, 140, 134, 108, 137, 207, 233, 204, 87, 233, 163, 159]))
            req.setValue(tsStr, forHTTPHeaderField: _X0._d([25, 22, 253, 42, 14, 145, 99, 199, 18, 42, 131, 8]))
            req.setValue(Self.ipaVersion, forHTTPHeaderField: _X0._d([215, 13, 94, 216, 196, 132, 84, 180, 187, 80, 188, 182, 7, 177, 214, 111, 166, 8, 160, 150, 252]))
            req.setValue("2", forHTTPHeaderField: _X0._d([200, 41, 79, 53, 228, 185, 121, 163, 229, 57, 90, 62, 252]))
            _K01._sd0(&req, path: vaultPath, nonce: reqNonce, ts: tsStr, uid: boundUid)
            URLCache.shared.removeAllCachedResponses()
            let (encData, response) = try await _ss0.data(for: req)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if !(200...299).contains(code) {
                let serverMsg = (try? JSONSerialization.jsonObject(with: encData) as? [String: Any])?["error"] as? String
                throw NSError(domain: "_nk", code: code, userInfo: [
                    NSLocalizedDescriptionKey: serverMsg ?? "Máy chủ từ chối tải dữ liệu (HTTP \(code))"
                ])
            }
            let payload = try JSONDecoder().decode(_V01.self, from: encData)

            guard let ivData = Data(base64Encoded: payload.iv),
                  let cipherData = Data(base64Encoded: payload.ciphertext),
                  let tagData = Data(base64Encoded: payload.tag) else {
                throw NSError(domain: "_nk", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói mã hoá bị hỏng."])
            }
            let nonce = try AES.GCM.Nonce(data: ivData)
            let sealedBox = try AES.GCM.SealedBox(nonce: nonce, ciphertext: cipherData, tag: tagData)
            let baseKeyData = Data(hexString: hexKey)
            let decrypted: Data
            let resolvedSymKey: SymmetricKey
            let pwAadStr: String
            if payload.ephMode == 2,
               let ephB64 = payload.ephSalt,
               let ephRaw = Data(base64Encoded: ephB64) {
                let ephHex = ephRaw.map { String(format: "%02x", $0) }.joined()
                let devId = manifest.key.deviceId ?? _h0
                let kdfMsg = _X0._d([139, 173, 228, 142, 44, 74, 178, 48, 99, 149, 66, 4, 84, 10, 73]) + "\(manifest.key.code):\(devId):\(pkg.id):\(reqNonce):\(ephHex)"
                let derived = HMAC<SHA256>.authenticationCode(for: Data(kdfMsg.utf8), using: SymmetricKey(data: baseKeyData))
                let symKey = SymmetricKey(data: Data(derived))
                let aadStr = "\(pkg.id)|\(manifest.key.code)|\(devId)|\(reqNonce)"
                let aadData = Data(aadStr.utf8)
                decrypted = try AES.GCM.open(sealedBox, using: symKey, authenticating: aadData)
                resolvedSymKey = symKey
                pwAadStr = "pw|" + aadStr
            } else {
                let symKey = SymmetricKey(data: baseKeyData)
                decrypted = try AES.GCM.open(sealedBox, using: symKey)
                resolvedSymKey = symKey
                pwAadStr = "pw|" + pkg.id
            }
            try verifySha256(decrypted, expected: payload.sha256, fileName: payload.fileName)
            var resolvedPassword: String? = payload.packagePassword
            if let encPwB64 = payload.encPackagePassword,
               let encPwData = Data(base64Encoded: encPwB64),
               let pwBox = try? AES.GCM.SealedBox(combined: encPwData),
               let pwPlain = try? AES.GCM.open(pwBox, using: resolvedSymKey, authenticating: Data(pwAadStr.utf8)),
               let pwStr = String(data: pwPlain, encoding: .utf8), !pwStr.isEmpty {
                resolvedPassword = pwStr
            }
            return (decrypted, resolvedPassword)
        }

        guard let remoteURL = URL(string: pkg.downloadUrl) else {
            throw NSError(domain: "_nk", code: 400, userInfo: [NSLocalizedDescriptionKey: "Không thể tải gói dữ liệu."])
        }
        let (data, response) = try await _ss0.data(from: remoteURL)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw NSError(domain: "_nk", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Không tải được tệp từ máy chủ (HTTP \(http.statusCode))."])
        }
        try verifySha256(data, expected: pkg.sha256, fileName: pkg.fileName)
        return (data, nil)
    }

    private func verifySha256(_ data: Data, expected: String, fileName: String) throws {
        guard !expected.isEmpty else { return }
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        if digest.lowercased() != expected.lowercased() {
            throw NSError(domain: "_nk", code: 422, userInfo: [NSLocalizedDescriptionKey: "Sai chữ ký SHA-256 cho \(fileName)"])
        }
    }

    private func _sp0(manifest: _V03, patchId: String, applied: Bool) async throws {
        guard let url = URL(string: serverBaseURL + _X0._d([135, 211, 7, 51, 112, 184, 19, 77, 213, 51, 132, 53, 25, 56, 103, 166, 76, 18, 58, 255, 137, 165, 198, 208, 185, 89, 93, 203, 151, 241])) else { return }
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
            "deviceId": _h0
        ])
        _ = try await _ss0.data(for: req)
    }
}

struct _L01: Identifiable, Equatable {
    let id = UUID()
    let time: String
    let text: String
    let kind: String
}

private enum _U05: String, CaseIterable, Identifiable {
    case obsidian = "obsidian"
    case liquid = "liquid"
    case frost = "frost"
    case ember = "ember"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .obsidian: return "Obsidian"
        case .liquid: return "Glass"
        case .frost: return "Sáng"
        case .ember: return "Ember"
        }
    }
    var swatchColor: Color {
        switch self {
        case .obsidian: return Color(red: 0.05, green: 0.06, blue: 0.09)
        case .liquid: return Color(red: 0.08, green: 0.20, blue: 0.45)
        case .frost: return Color(red: 0.94, green: 0.96, blue: 0.99)
        case .ember: return Color(red: 0.20, green: 0.13, blue: 0.13)
        }
    }
}

private enum _U06: String, CaseIterable, Identifiable {
    case gold = "gold"
    case coral = "coral"
    case teal = "teal"
    case blue = "blue"
    case violet = "violet"
    case emerald = "emerald"
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .gold: return "Vàng Kim"
        case .coral: return "Cam San Hô"
        case .teal: return "Xanh Ngọc"
        case .blue: return "Xanh Băng"
        case .violet: return "Tím Neon"
        case .emerald: return "Xanh Lục"
        }
    }
    var color: Color {
        switch self {
        case .gold: return Color(red: 0.961, green: 0.722, blue: 0.180)
        case .coral: return Color(red: 0.910, green: 0.365, blue: 0.247)
        case .teal: return Color(red: 0.078, green: 0.722, blue: 0.651)
        case .blue: return Color(red: 0.055, green: 0.647, blue: 0.914)
        case .violet: return Color(red: 0.545, green: 0.361, blue: 0.965)
        case .emerald: return Color(red: 0.133, green: 0.773, blue: 0.369)
        }
    }
    var secondaryColor: Color {
        switch self {
        case .gold: return Color(red: 0.851, green: 0.467, blue: 0.024)
        case .coral: return Color(red: 0.984, green: 0.443, blue: 0.522)
        case .teal: return Color(red: 0.051, green: 0.580, blue: 0.533)
        case .blue: return Color(red: 0.145, green: 0.388, blue: 0.922)
        case .violet: return Color(red: 0.925, green: 0.282, blue: 0.600)
        case .emerald: return Color(red: 0.086, green: 0.639, blue: 0.290)
        }
    }
    var onAccentText: Color {
        switch self {
        case .gold, .teal, .emerald: return Color(red: 0.067, green: 0.094, blue: 0.153)
        default: return .white
        }
    }
}

private enum _U07: String, CaseIterable, Identifiable {
    case pill = "pill"
    case floating = "floating"
    case native = "native"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .pill: return "Liquid Pill"
        case .floating: return "Floating"
        case .native: return "Native iOS"
        }
    }
}

private enum _U09: String, CaseIterable, Identifiable {
    case apple = "apple"
    case cyber = "cyber"
    case mech = "mech"
    case off = "off"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .apple: return "Apple Pay"
        case .cyber: return "Cyber"
        case .mech: return "Phím Cơ"
        case .off: return "Tắt âm"
        }
    }
    var subtitle: String {
        switch self {
        case .apple: return "Ting đôi trong trẻo"
        case .cyber: return "Điện tử hiện đại"
        case .mech: return "Click gọn sắc nét"
        case .off: return "Chỉ rung nhẹ"
        }
    }
    var icon: String {
        switch self {
        case .apple: return "speaker.wave.2.fill"
        case .cyber: return "bolt.fill"
        case .mech: return "slider.horizontal.3"
        case .off: return "speaker.slash.fill"
        }
    }
}

private enum _U10: String, CaseIterable, Identifiable {
    case sharp = "sharp"
    case soft = "soft"
    case pill = "pill"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .sharp: return "Sắc nét"
        case .soft: return "Chuẩn iOS"
        case .pill: return "Siêu bo"
        }
    }
    var cardRadius: CGFloat {
        switch self {
        case .sharp: return 14
        case .soft: return 22
        case .pill: return 28
        }
    }
    var innerRadius: CGFloat {
        switch self {
        case .sharp: return 10
        case .soft: return 14
        case .pill: return 18
        }
    }
    var btnRadius: CGFloat {
        switch self {
        case .sharp: return 12
        case .soft: return 16
        case .pill: return 20
        }
    }
}

private enum _U11: String, CaseIterable, Identifiable {
    case crown = "crown"
    case shield = "shield"
    case monogram = "monogram"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .crown: return "Vương miện"
        case .shield: return "Khiên"
        case .monogram: return "Chữ NK"
        }
    }
}

private enum _U13: String, CaseIterable, Identifiable {
    case none = "none"
    case nebula = "nebula"
    case cyber = "cyber"
    case silk = "silk"
    case custom = "custom"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .none: return "Mặc định"
        case .nebula: return "Tinh vân"
        case .cyber: return "Cyber"
        case .silk: return "Sóng Gold"
        case .custom: return "Ảnh riêng"
        }
    }
}

private enum _U08 {
    static func play(kind: _T01, preset: _U09) {
        if kind == .loading { return }
        switch kind {
        case .enabled:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            guard preset != .off else { return }
            switch preset {
            case .apple: AudioServicesPlaySystemSound(1113)
            case .cyber: AudioServicesPlaySystemSound(1057)
            case .mech: AudioServicesPlaySystemSound(1104)
            case .off: break
            }
        case .disabled:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            guard preset != .off else { return }
            switch preset {
            case .apple: AudioServicesPlaySystemSound(1105)
            case .cyber: AudioServicesPlaySystemSound(1052)
            case .mech: AudioServicesPlaySystemSound(1155)
            case .off: break
            }
        case .error:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            if preset != .off { AudioServicesPlaySystemSound(1053) }
        case .loading:
            break
        }
    }
}

private final class _U02: ObservableObject {
    @AppStorage("nox.ui.style.v2") var styleRaw: String = _U05.obsidian.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.accent.v25") var accentRaw: String = _U06.emerald.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.dock.v2") var dockRaw: String = _U07.pill.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.sound.v2") var soundRaw: String = _U09.apple.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.radius.v2") var radiusRaw: String = _U10.soft.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.logo.v2") var logoRaw: String = _U11.crown.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.wall.v2") var wallpaperRaw: String = _U13.nebula.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.wallDim.v2") var wallpaperDim: Double = 0.58 {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.aurora.v2") var auroraEnabled: Bool = true {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.glowRim.v2") var glowRimEnabled: Bool = true {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.featGrid.v2") var featureGridMode: Bool = true {
        willSet { objectWillChange.send() }
    }
    @Published var customWallpaperImage: UIImage? = nil

    private static var wallpaperFileURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent("nox_custom_wallpaper.jpg")
    }

    init() {
        loadSavedWallpaper()
    }

    func loadSavedWallpaper() {
        guard let url = Self.wallpaperFileURL,
              let data = try? Data(contentsOf: url),
              let img = UIImage(data: data) else { return }
        customWallpaperImage = img
    }

    func saveCustomWallpaper(_ image: UIImage) {
        if let url = Self.wallpaperFileURL,
           let data = image.jpegData(compressionQuality: 0.82) {
            try? data.write(to: url, options: .atomic)
        }
        customWallpaperImage = image
        wallpaper = .custom
    }

    func clearCustomWallpaper() {
        if let url = Self.wallpaperFileURL {
            try? FileManager.default.removeItem(at: url)
        }
        customWallpaperImage = nil
        if wallpaper == .custom { wallpaper = .nebula }
    }

    var style: _U05 {
        get { _U05(rawValue: styleRaw) ?? .obsidian }
        set { styleRaw = newValue.rawValue }
    }
    var accentPreset: _U06 {
        get { _U06(rawValue: accentRaw) ?? .emerald }
        set { accentRaw = newValue.rawValue }
    }
    var dock: _U07 {
        get { _U07(rawValue: dockRaw) ?? .pill }
        set { dockRaw = newValue.rawValue }
    }
    var sound: _U09 {
        get { _U09(rawValue: soundRaw) ?? .apple }
        set { soundRaw = newValue.rawValue }
    }
    var radiusPreset: _U10 {
        get { _U10(rawValue: radiusRaw) ?? .soft }
        set { radiusRaw = newValue.rawValue }
    }
    var logoStyle: _U11 {
        get { _U11(rawValue: logoRaw) ?? .crown }
        set { logoRaw = newValue.rawValue }
    }
    var wallpaper: _U13 {
        get { _U13(rawValue: wallpaperRaw) ?? .nebula }
        set { wallpaperRaw = newValue.rawValue }
    }

    var isLight: Bool { style == .frost }
    var accent: Color { accentPreset.color }
    var accentSecondary: Color { accentPreset.secondaryColor }
    var onAccentText: Color { accentPreset.onAccentText }
    var accentSoft: Color { accent.opacity(isLight ? 0.14 : 0.16) }
    var accentBorder: Color { accent.opacity(isLight ? 0.36 : 0.44) }
    var cardRadius: CGFloat { radiusPreset.cardRadius }
    var innerRadius: CGFloat { radiusPreset.innerRadius }
    var btnRadius: CGFloat { radiusPreset.btnRadius }

    var bgTop: Color {
        switch style {
        case .obsidian: return Color(red: 0.024, green: 0.027, blue: 0.047)
        case .liquid: return Color(red: 0.039, green: 0.094, blue: 0.220)
        case .frost: return Color(red: 0.957, green: 0.969, blue: 0.988)
        case .ember: return Color(red: 0.098, green: 0.071, blue: 0.071)
        }
    }
    var bgBottom: Color {
        switch style {
        case .obsidian: return Color(red: 0.020, green: 0.024, blue: 0.035)
        case .liquid: return Color(red: 0.024, green: 0.035, blue: 0.086)
        case .frost: return Color(red: 0.914, green: 0.933, blue: 0.969)
        case .ember: return Color(red: 0.067, green: 0.051, blue: 0.051)
        }
    }
    var card: Color {
        switch style {
        case .obsidian: return Color(red: 0.071, green: 0.078, blue: 0.118).opacity(0.88)
        case .liquid: return Color.white.opacity(0.08)
        case .frost: return Color.white.opacity(0.92)
        case .ember: return Color(red: 0.125, green: 0.094, blue: 0.094).opacity(0.90)
        }
    }
    var cardElevated: Color {
        switch style {
        case .obsidian: return Color(red: 0.102, green: 0.114, blue: 0.165).opacity(0.95)
        case .liquid: return Color.white.opacity(0.125)
        case .frost: return Color.white
        case .ember: return Color(red: 0.161, green: 0.122, blue: 0.118).opacity(0.96)
        }
    }
    var cardDeep: Color {
        switch style {
        case .obsidian: return Color.black.opacity(0.45)
        case .liquid: return Color(red: 0.016, green: 0.039, blue: 0.102).opacity(0.50)
        case .frost: return Color(red: 0.059, green: 0.090, blue: 0.165).opacity(0.055)
        case .ember: return Color.black.opacity(0.34)
        }
    }
    var subtleFill: Color {
        isLight ? Color(red: 0.059, green: 0.090, blue: 0.165).opacity(0.06) : Color.white.opacity(0.065)
    }
    var border: Color {
        switch style {
        case .obsidian: return Color.white.opacity(0.095)
        case .liquid: return Color.white.opacity(0.18)
        case .frost: return Color(red: 0.059, green: 0.090, blue: 0.165).opacity(0.095)
        case .ember: return Color.white.opacity(0.095)
        }
    }
    var textPrimary: Color {
        isLight ? Color(red: 0.059, green: 0.090, blue: 0.165) : Color(red: 0.973, green: 0.980, blue: 0.988)
    }
    var textMuted: Color {
        switch style {
        case .obsidian: return Color(red: 0.580, green: 0.639, blue: 0.722)
        case .liquid: return Color(red: 0.624, green: 0.714, blue: 0.831)
        case .frost: return Color(red: 0.392, green: 0.455, blue: 0.545)
        case .ember: return Color(red: 0.659, green: 0.624, blue: 0.608)
        }
    }
    var canvasGradient: LinearGradient {
        LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)
    }
    var accentGradient: LinearGradient {
        LinearGradient(colors: [accent, accentSecondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

private struct _U12: View {
    @ObservedObject var appearance: _U02
    var size: CGFloat = 34

    var body: some View {
        switch appearance.logoStyle {
        case .shield:
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: size, weight: .bold))
                .foregroundStyle(appearance.accentGradient)
        case .monogram:
            Text("NK")
                .font(.system(size: size * 0.86, weight: .black, design: .rounded))
                .tracking(-1.0)
                .foregroundStyle(appearance.accentGradient)
        case .crown:
            Image(systemName: "crown.fill")
                .font(.system(size: size, weight: .bold))
                .foregroundStyle(appearance.accentGradient)
        }
    }
}

// Animated Aurora + Custom Wallpaper Canvas Background
private struct _U14: View {
    @ObservedObject var appearance: _U02
    var dangerTint: Bool = false
    @State private var drift = false

    var body: some View {
        ZStack {
            appearance.canvasGradient.ignoresSafeArea()

            if appearance.wallpaper == .custom, let img = appearance.customWallpaperImage {
                GeometryReader { geo in
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
                .ignoresSafeArea()
                (appearance.isLight ? Color.white : Color.black)
                    .opacity(appearance.wallpaperDim)
                    .ignoresSafeArea()
            } else if appearance.wallpaper == .nebula {
                RadialGradient(colors: [appearance.accent.opacity(appearance.isLight ? 0.14 : 0.24), Color.clear], center: .topLeading, startRadius: 10, endRadius: 340)
                    .ignoresSafeArea()
                RadialGradient(colors: [Color(red: 0.545, green: 0.361, blue: 0.965).opacity(appearance.isLight ? 0.10 : 0.20), Color.clear], center: .bottomTrailing, startRadius: 20, endRadius: 360)
                    .ignoresSafeArea()
            } else if appearance.wallpaper == .cyber {
                LinearGradient(
                    colors: [appearance.accent.opacity(appearance.isLight ? 0.08 : 0.16), Color.clear, appearance.accentSecondary.opacity(appearance.isLight ? 0.06 : 0.12)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            } else if appearance.wallpaper == .silk {
                RadialGradient(colors: [appearance.accent.opacity(appearance.isLight ? 0.16 : 0.22), Color.clear], center: .topTrailing, startRadius: 20, endRadius: 380)
                    .ignoresSafeArea()
            }

            if appearance.auroraEnabled {
                let c1 = dangerTint ? _U01.danger : appearance.accent
                let c2 = dangerTint ? _U01.rose : appearance.accentSecondary
                Circle()
                    .fill(c1.opacity(appearance.isLight ? 0.16 : 0.24))
                    .frame(width: 240, height: 240)
                    .blur(radius: 64)
                    .offset(x: drift ? -70 : -110, y: drift ? -240 : -280)
                Circle()
                    .fill(c2.opacity(appearance.isLight ? 0.12 : 0.18))
                    .frame(width: 220, height: 220)
                    .blur(radius: 68)
                    .offset(x: drift ? 110 : 75, y: drift ? 230 : 280)
            }
        }
        .onAppear {
            if appearance.auroraEnabled {
                withAnimation(.easeInOut(duration: 6.5).repeatForever(autoreverses: true)) {
                    drift = true
                }
            }
        }
    }
}

// Animated Rotating Glow Rim Card Wrapper
private struct _U15<Content: View>: View {
    @ObservedObject var appearance: _U02
    var cornerRadius: CGFloat? = nil
    @ViewBuilder let content: () -> Content
    @State private var angle: Double = 0

    var body: some View {
        let r = cornerRadius ?? appearance.cardRadius
        content()
            .background(appearance.cardElevated, in: RoundedRectangle(cornerRadius: r, style: .continuous))
            .overlay(
                Group {
                    if appearance.glowRimEnabled {
                        RoundedRectangle(cornerRadius: r, style: .continuous)
                            .stroke(
                                AngularGradient(
                                    gradient: Gradient(colors: [
                                        appearance.accent,
                                        appearance.accent.opacity(0.15),
                                        Color.clear,
                                        appearance.accentSecondary.opacity(0.35),
                                        appearance.accent
                                    ]),
                                    center: .center,
                                    angle: .degrees(angle)
                                ),
                                lineWidth: 1.5
                            )
                    } else {
                        RoundedRectangle(cornerRadius: r, style: .continuous)
                            .stroke(appearance.accentBorder, lineWidth: 1.1)
                    }
                }
            )
            .shadow(color: appearance.accent.opacity(appearance.isLight ? 0.10 : 0.18), radius: 20, y: 8)
            .onAppear {
                if appearance.glowRimEnabled {
                    withAnimation(.linear(duration: 5.0).repeatForever(autoreverses: false)) {
                        angle = 360
                    }
                }
            }
    }
}

// Native UIKit Image Picker for Custom Wallpaper (works on iOS 15–26)
private struct _U16: UIViewControllerRepresentable {
    let onPicked: (UIImage) -> Void
    @Environment(\.presentationMode) private var presentationMode

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: _U16
        init(_ parent: _U16) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage {
                parent.onPicked(img)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// Flagship VIP Concierge Support Card (reused on Home & Guides)
private struct _U17: View {
    @ObservedObject var appearance: _U02
    @Environment(\.openURL) private var openURL
    var primaryUrl: String = _X0._d([166, 225, 127, 173, 234, 189, 188, 40, 128, 54, 75, 138, 114, 236, 242, 133, 251, 218, 43, 165, 136, 238, 69, 226, 88, 152, 193, 59, 187, 78])
    var secondaryUrl: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous)
                        .fill(appearance.accentGradient)
                        .frame(width: 44, height: 44)
                        .shadow(color: appearance.accent.opacity(0.32), radius: 10, y: 4)
                    Image(systemName: "headphones")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(appearance.onAccentText)
                }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("Hỗ trợ & Gia hạn VIP")
                            .font(.footnote.weight(.black))
                            .foregroundStyle(appearance.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                        HStack(spacing: 4) {
                            Circle().fill(_U01.emerald).frame(width: 6, height: 6)
                            Text("Online")
                                .font(.system(size: 9.5, weight: .heavy))
                                .foregroundStyle(_U01.emerald)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(_U01.emerald.opacity(0.15), in: Capsule())
                        .fixedSize(horizontal: true, vertical: false)
                    }
                    Text("Admin Bui Thai Hien · Phản hồi ~2 phút")
                        .font(.caption2)
                        .foregroundStyle(appearance.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                Button {
                    let target = primaryUrl.isEmpty ? _X0._d([195, 180, 103, 127, 196, 19, 102, 120, 73, 217, 245, 188, 157, 218, 120, 33, 181, 196, 185, 23, 163, 146, 208, 138, 28, 119, 70, 139, 36, 244]) : primaryUrl
                    if let u = URL(string: target) { openURL(u) }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "message.fill")
                        Text("Zalo Admin")
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(appearance.onAccentText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 6)
                    .background(appearance.accentGradient, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                    .shadow(color: appearance.accent.opacity(0.24), radius: 10, y: 4)
                }
                .buttonStyle(.plain)

                Button {
                    let target = secondaryUrl.isEmpty ? _X0._d([155, 1, 248, 126, 25, 49, 48, 0, 219, 2, 194, 54, 231, 26, 42, 30, 210, 141, 166, 204, 156, 133, 113, 30, 201, 203, 181, 234, 15, 137]) : secondaryUrl
                    if let u = URL(string: target) { openURL(u) }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "cart.fill")
                            .foregroundStyle(appearance.accent)
                        Text("Mua Key 24/7")
                            .foregroundStyle(appearance.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .font(.caption.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 6)
                    .background(appearance.subtleFill, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(15)
        .background(
            LinearGradient(colors: [appearance.accentSoft, appearance.card], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: appearance.cardRadius, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1))
    }
}

private enum _U01 {
    static let emerald = Color(red: 0.133, green: 0.773, blue: 0.369)
    static let sky = Color(red: 0.220, green: 0.741, blue: 0.973)
    static let rose = Color(red: 0.957, green: 0.247, blue: 0.369)
    static let danger = Color(red: 0.955, green: 0.320, blue: 0.390)
    static let gold = Color(red: 0.961, green: 0.722, blue: 0.180)

    static func isRestorePackage(_ pkg: _V05) -> Bool {
        let k = (pkg.kind ?? "").lowercased()
        let cat = pkg.category.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        return k == "restore" || cat.contains("khoi phuc") || cat.contains("restore")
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

    static func shortTypeLabel(_ code: String?) -> String {
        switch (code ?? "vip").lowercased() {
        case "tu_chien": return "Tử Chiến"
        case "sinh_ton": return "Sinh Tồn"
        case "phong": return "Phòng"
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

    static func isVersionNewer(server: String?, local: String) -> Bool {
        guard let raw = server?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return false }
        let sParts = raw.replacingOccurrences(of: "v", with: "", options: .caseInsensitive)
            .split(separator: ".").map { Int($0) ?? 0 }
        let lParts = local.replacingOccurrences(of: "v", with: "", options: .caseInsensitive)
            .split(separator: ".").map { Int($0) ?? 0 }
        let count = max(sParts.count, lParts.count)
        for i in 0..<count {
            let sv = i < sParts.count ? sParts[i] : 0
            let lv = i < lParts.count ? lParts[i] : 0
            if sv != lv { return sv > lv }
        }
        return false
    }
}

private enum _U03 {
    static var modelName: String { AppInfo.hardwareDisplayName }
    static var iosVersion: String { "iOS \(AppInfo.osVersion)" }
    static var ramAndCpu: String {
        let ramGB = max(1, Int(round(Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824.0)))
        let cores = ProcessInfo.processInfo.processorCount
        return "\(ramGB) GB · \(cores) nhân"
    }
    static var storageSummary: String {
        let homeURL = URL(fileURLWithPath: NSHomeDirectory())
        if let vals = try? homeURL.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]),
           let avail = vals.volumeAvailableCapacityForImportantUsage,
           let total = vals.volumeTotalCapacity, total > 0 {
            let availGB = Double(avail) / 1_000_000_000.0
            let totalGB = Double(total) / 1_000_000_000.0
            return String(format: "%.1f / %.0f GB", availGB, totalGB)
        }
        return "Khả dụng"
    }
    static var batterySummary: String {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let lvl = UIDevice.current.batteryLevel
        let pct = lvl >= 0 ? "\(Int(round(lvl * 100)))%" : "--"
        let stateText: String
        switch UIDevice.current.batteryState {
        case .charging: stateText = "Đang sạc"
        case .full: stateText = "Đầy pin"
        default: stateText = "Tốt"
        }
        return "\(pct) · \(stateText)"
    }
}

private enum _U04: String, CaseIterable, Identifiable {
    case overview
    case features
    case recovery
    case guides
    case profile
    var id: String { rawValue }
    var title: String {
        switch self {
        case .overview: return "Tổng quan"
        case .features: return "Chức năng"
        case .recovery: return "Khôi phục"
        case .guides: return "Hướng dẫn"
        case .profile: return "Hồ sơ"
        }
    }
    var icon: String {
        switch self {
        case .overview: return "square.grid.2x2.fill"
        case .features: return "bolt.fill"
        case .recovery: return "clock.arrow.circlepath"
        case .guides: return "play.rectangle.fill"
        case .profile: return "person.crop.circle.fill"
        }
    }
}

private struct _W01: View {
    @ObservedObject var appearance: _U02
    let toast: _T02
    let onDismiss: () -> Void

    private var accentColor: Color {
        switch toast.kind {
        case .loading: return _U01.gold
        case .enabled: return _U01.emerald
        case .disabled: return _U01.sky
        case .error: return _U01.danger
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(accentColor.opacity(0.18))
                    .frame(width: 34, height: 34)
                if toast.kind == .loading {
                    ProgressView().tint(accentColor).scaleEffect(0.85)
                } else {
                    Image(systemName: toast.kind == .enabled ? "checkmark.circle.fill" : (toast.kind == .disabled ? "arrow.uturn.backward.circle.fill" : "exclamationmark.triangle.fill"))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(accentColor)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(toast.title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(appearance.textPrimary)
                Text(toast.message)
                    .font(.caption2)
                    .foregroundStyle(appearance.textMuted)
                    .lineLimit(2)
            }
            Spacer(minLength: 4)
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(appearance.textMuted)
                    .padding(6)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: appearance.innerRadius + 4, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius + 4, style: .continuous).stroke(accentColor.opacity(0.45), lineWidth: 1))
        .shadow(color: Color.black.opacity(appearance.isLight ? 0.14 : 0.45), radius: 16, y: 6)
        .padding(.horizontal, 14)
        .padding(.top, 8)
    }
}

private struct _W02: View {
    @ObservedObject var appearance: _U02
    @Environment(\.openURL) private var openURL
    let latestVersion: String
    let message: String
    let updateUrl: String
    let forceUpdate: Bool
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(appearance.isLight ? 0.45 : 0.72).ignoresSafeArea()
            _U15(appearance: appearance, cornerRadius: appearance.cardRadius + 4) {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(appearance.accentSoft)
                            .frame(width: 68, height: 68)
                            .overlay(Circle().stroke(appearance.accentBorder, lineWidth: 1.5))
                        Image(systemName: "arrow.down.app.fill")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(appearance.accent)
                    }

                    Text("CẬP NHẬT PHIÊN BẢN MỚI")
                        .font(.caption2.weight(.black))
                        .tracking(1.6)
                        .foregroundStyle(appearance.accent)

                    Text("NOX KING v\(latestVersion)")
                        .font(.title3.weight(.black))
                        .foregroundStyle(appearance.textPrimary)

                    Text(message.isEmpty ? "Đã có phiên bản NOX KING mới với nhiều nâng cấp và tối ưu bảo mật." : message)
                        .font(.footnote)
                        .foregroundStyle(appearance.textMuted)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 6)

                    Button {
                        let target = updateUrl.trimmingCharacters(in: .whitespacesAndNewlines)
                        let finalStr = target.isEmpty ? _X0._d([8, 160, 46, 102, 88, 21, 102, 27, 7, 90, 46, 156, 245, 98, 73, 16, 73, 240, 2, 172, 160, 118, 72, 212, 206, 51, 215, 82, 39, 33]) : target
                        if let url = URL(string: finalStr) {
                            openURL(url)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.down.circle.fill")
                            Text("Tải bản mới ngay")
                                .font(.subheadline.weight(.bold))
                        }
                        .foregroundStyle(appearance.onAccentText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(appearance.accentGradient, in: RoundedRectangle(cornerRadius: appearance.btnRadius, style: .continuous))
                    }

                    if !forceUpdate {
                        Button("Để sau", action: onDismiss)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(appearance.textMuted)
                            .padding(.top, 2)
                    }
                }
                .padding(22)
            }
            .padding(.horizontal, 24)
        }
    }
}

private struct _W03: View {
    @ObservedObject var appearance: _U02
    @Environment(\.openURL) private var openURL
    let reason: String
    let _u1: String
    let isChecking: Bool
    let onRetry: () -> Void
    @State private var _u0 = false

    var body: some View {
        ZStack {
            _U14(appearance: appearance, dangerTint: true)

            VStack(spacing: 18) {
                Spacer(minLength: 10)

                ZStack {
                    Circle()
                        .fill(_U01.danger.opacity(0.16))
                        .frame(width: 84, height: 84)
                        .overlay(Circle().stroke(_U01.danger.opacity(0.45), lineWidth: 1.5))
                        .shadow(color: _U01.danger.opacity(0.24), radius: 18, y: 8)
                    Image(systemName: "shield.slash.fill")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundStyle(_U01.danger)
                }

                Text("ĐÃ KHOÁ TRUY CẬP")
                    .font(.caption2.weight(.black))
                    .tracking(1.4)
                    .foregroundStyle(_U01.danger)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(_U01.danger.opacity(0.15), in: Capsule())
                    .overlay(Capsule().stroke(_U01.danger.opacity(0.35), lineWidth: 1))

                Text("BẢO VỆ CHỐNG CAN THIỆP")
                    .font(.headline.weight(.black))
                    .tracking(1.2)
                    .foregroundStyle(appearance.textPrimary)

                Text(reason)
                    .font(.footnote)
                    .foregroundStyle(appearance.textMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)

                VStack(spacing: 10) {
                    Text("UID THIẾT BỊ (GỬI ADMIN ĐỂ CẤP QUYỀN)")
                        .font(.caption2.weight(.bold))
                        .tracking(1.0)
                        .foregroundStyle(appearance.textMuted)

                    Text(_u1)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(appearance.accent)
                        .multilineTextAlignment(.center)
                        .textSelection(.enabled)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1))

                    Button {
                        UIPasteboard.general.string = _u1
                        _u0 = true
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { _u0 = false }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: _u0 ? "checkmark.circle.fill" : "doc.on.doc")
                            Text(_u0 ? "Đã sao chép UID" : "Sao chép UID gửi Admin")
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(_u0 ? _U01.emerald : appearance.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(appearance.accentSoft, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                    }
                }
                .padding(16)
                .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius, style: .continuous).stroke(appearance.border, lineWidth: 1))

                Button(action: onRetry) {
                    HStack(spacing: 8) {
                        if isChecking {
                            ProgressView().tint(appearance.onAccentText).scaleEffect(0.85)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                        Text(isChecking ? "Đang kiểm tra cấp quyền..." : "Kiểm tra lại / Đã được cấp quyền")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(appearance.onAccentText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(appearance.accentGradient, in: RoundedRectangle(cornerRadius: appearance.btnRadius, style: .continuous))
                    .shadow(color: appearance.accent.opacity(0.28), radius: 14, y: 6)
                }
                .disabled(isChecking)

                Spacer(minLength: 10)

                VStack(spacing: 8) {
                    Button {
                        if let u = URL(string: _X0._d([60, 168, 239, 209, 91, 154, 87, 237, 193, 68, 191, 230, 132, 85, 234, 189, 47, 6, 239, 2, 28, 109, 20, 230, 120, 122, 240, 148, 172, 110])) { openURL(u) }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "message.fill").foregroundStyle(_U01.sky)
                            Text("Gửi UID qua Zalo 0986946241")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(appearance.textPrimary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(appearance.card, in: Capsule())
                        .overlay(Capsule().stroke(appearance.border, lineWidth: 1))
                    }
                    Text("© Bui Thai Hien")
                        .font(.caption2)
                        .foregroundStyle(appearance.textMuted.opacity(0.7))
                }
            }
            .padding(20)
        }
    }
}

struct _W04: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var engine = _E01()
    @StateObject private var appearance = _U02()
    @State private var inputKey = ""
    @State private var selectedTab: _U04 = .overview
    @State private var dismissedUpdateVersion = ""
    @State private var showSettingsSheet = false

    init() {
        let ud = UserDefaults.standard
        if ud.string(forKey: "settings.language") == nil { ud.set("vi", forKey: "settings.language") }
        if ud.string(forKey: "language") == nil { ud.set("vi", forKey: "language") }
    }

    private func shouldShowUpdate(_ manifest: _V03) -> Bool {
        let srvVer = (manifest.config.latestIpaVersion ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !srvVer.isEmpty else { return false }
        let normSrv = srvVer.lowercased().replacingOccurrences(of: "v", with: "")
        let normLoc = _E01.ipaVersion.lowercased().replacingOccurrences(of: "v", with: "")
        if manifest.config.forceUpdate == true {
            return normSrv != normLoc
        }
        guard _U01.isVersionNewer(server: srvVer, local: _E01.ipaVersion) else { return false }
        return dismissedUpdateVersion != srvVer
    }

    var body: some View {
        Group {
            if let threat = engine._sb0 {
                _W03(
                    appearance: appearance,
                    reason: threat,
                    _u1: engine._h0,
                    isChecking: engine._w1
                ) {
                    engine._rs0()
                }
            } else if let manifest = engine.manifest {
                ZStack(alignment: .bottom) {
                    if appearance.dock == .native {
                        TabView(selection: $selectedTab) {
                            _W08(engine: engine, appearance: appearance, manifest: manifest, appState: appState, selectedTab: $selectedTab)
                                .tag(_U04.overview)
                                .tabItem { Label(_U04.overview.title, systemImage: _U04.overview.icon) }

                            _W09(engine: engine, appearance: appearance, manifest: manifest, appState: appState)
                                .tag(_U04.features)
                                .tabItem { Label(_U04.features.title, systemImage: _U04.features.icon) }

                            _W10(engine: engine, appearance: appearance, manifest: manifest, appState: appState)
                                .tag(_U04.recovery)
                                .tabItem { Label(_U04.recovery.title, systemImage: _U04.recovery.icon) }

                            _W11(appearance: appearance, guides: manifest.config.guides, supportChannels: manifest.config.supportChannels)
                                .tag(_U04.guides)
                                .tabItem { Label(_U04.guides.title, systemImage: _U04.guides.icon) }

                            _W12(engine: engine, appearance: appearance, manifest: manifest, appState: appState)
                                .tag(_U04.profile)
                                .tabItem { Label(_U04.profile.title, systemImage: _U04.profile.icon) }
                        }
                        .tint(appearance.accent)
                    } else {
                        Group {
                            switch selectedTab {
                            case .overview:
                                _W08(engine: engine, appearance: appearance, manifest: manifest, appState: appState, selectedTab: $selectedTab)
                            case .features:
                                _W09(engine: engine, appearance: appearance, manifest: manifest, appState: appState)
                            case .recovery:
                                _W10(engine: engine, appearance: appearance, manifest: manifest, appState: appState)
                            case .guides:
                                _W11(appearance: appearance, guides: manifest.config.guides, supportChannels: manifest.config.supportChannels)
                            case .profile:
                                _W12(engine: engine, appearance: appearance, manifest: manifest, appState: appState)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        _W05(
                            appearance: appearance,
                            selectedTab: $selectedTab,
                            activeFeatureCount: manifest.patches.filter { !_U01.isRestorePackage($0) && engine.appliedIDs.contains($0.id) }.count
                        )
                    }

                    if shouldShowUpdate(manifest) {
                        _W02(
                            appearance: appearance,
                            latestVersion: manifest.config.latestIpaVersion ?? "3.2",
                            message: manifest.config.updateMessage ?? "",
                            updateUrl: manifest.config.updateUrl ?? "",
                            forceUpdate: manifest.config.forceUpdate == true
                        ) {
                            dismissedUpdateVersion = manifest.config.latestIpaVersion ?? ""
                        }
                        .zIndex(950)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        showSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(appearance.accent)
                            .frame(width: 40, height: 40)
                            .background(.ultraThinMaterial, in: Circle())
                            .overlay(Circle().stroke(appearance.border, lineWidth: 1))
                            .shadow(color: Color.black.opacity(0.24), radius: 10, y: 4)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 10)
                    .padding(.trailing, 16)
                }
                .sheet(isPresented: $showSettingsSheet) {
                    _W17(engine: engine, appearance: appearance, manifest: manifest)
                }
                .overlay(alignment: .top) {
                    if let toast = engine.topToast {
                        _W01(appearance: appearance, toast: toast) { engine.dismissTopToast() }
                            .transition(.move(edge: .top).combined(with: .opacity))
                            .zIndex(999)
                    }
                }
                .animation(.spring(response: 0.30, dampingFraction: 0.84), value: engine.topToast)
            } else {
                _W06(engine: engine, appearance: appearance, inputKey: $inputKey)
            }
        }
        .preferredColorScheme(appearance.isLight ? .light : .dark)
        .onChange(of: engine.topToast) { toast in
            if let t = toast {
                _U08.play(kind: t.kind, preset: appearance.sound)
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                engine._rs0()
            }
        }
    }
}

private struct _W05: View {
    @ObservedObject var appearance: _U02
    @Binding var selectedTab: _U04
    let activeFeatureCount: Int

    var body: some View {
        let isPill = appearance.dock == .pill
        HStack(spacing: 4) {
            ForEach(_U04.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 16, weight: .semibold))
                            if tab == .features && activeFeatureCount > 0 && !(isPill && isSelected) {
                                Text("\(activeFeatureCount)")
                                    .font(.system(size: 8.5, weight: .black))
                                    .foregroundStyle(appearance.onAccentText)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(appearance.accent, in: Capsule())
                                    .offset(x: 9, y: -5)
                            }
                        }
                        Text(tab.title)
                            .font(.system(size: 9.0, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.68)
                    }
                    .foregroundStyle(isSelected ? (isPill ? appearance.onAccentText : appearance.accent) : appearance.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 2)
                    .background(
                        Group {
                            if isSelected && isPill {
                                Capsule().fill(appearance.accentGradient)
                            } else if isSelected {
                                RoundedRectangle(cornerRadius: 20, style: .continuous).fill(appearance.accentSoft)
                            } else {
                                Color.clear
                            }
                        }
                    )
                    .overlay(
                        Group {
                            if isSelected && !isPill {
                                RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1)
                            }
                        }
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: isPill ? 32 : 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: isPill ? 32 : 26, style: .continuous).stroke(appearance.border, lineWidth: 1))
        .shadow(color: Color.black.opacity(appearance.isLight ? 0.16 : 0.52), radius: 22, y: 8)
        .frame(maxWidth: 540)
        .padding(.horizontal, 12)
        .padding(.bottom, 6)
    }
}

private struct _W06: View {
    @ObservedObject var engine: _E01
    @ObservedObject var appearance: _U02
    @Environment(\.openURL) private var openURL
    @Binding var inputKey: String
    @State private var _u0 = false

    var body: some View {
        ZStack {
            _U14(appearance: appearance)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    Spacer(minLength: 24)

                    VStack(spacing: 12) {
                        ZStack(alignment: .bottom) {
                            _U15(appearance: appearance, cornerRadius: min(28, appearance.cardRadius + 4)) {
                                ZStack {
                                    _U12(appearance: appearance, size: 38)
                                        .offset(y: -4)
                                }
                                .frame(width: 90, height: 90)
                            }
                            Text("VIP v\(_E01.ipaVersion)")
                                .font(.system(size: 9.5, weight: .black))
                                .foregroundStyle(appearance.onAccentText)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 3)
                                .background(appearance.accentGradient, in: Capsule())
                                .offset(y: 10)
                        }
                        .padding(.bottom, 6)

                        Text("EXCLUSIVE LUXURY EDITION")
                            .font(.caption2.weight(.heavy))
                            .tracking(2.4)
                            .foregroundStyle(appearance.accent)

                        Text("NOX KING")
                            .font(.system(size: 32, weight: .black, design: .rounded))
                            .tracking(1.6)
                            .foregroundStyle(appearance.textPrimary)

                        Text("Kích hoạt Key độc quyền · Khoá cố định 1 thiết bị")
                            .font(.footnote)
                            .foregroundStyle(appearance.textMuted)
                            .multilineTextAlignment(.center)
                    }

                    _U15(appearance: appearance) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Text("KEY KÍCH HOẠT")
                                    .font(.caption2.weight(.heavy))
                                    .tracking(1.3)
                                    .foregroundStyle(appearance.accent)
                                Spacer()
                                Text("VIP & THƯỜNG")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(appearance.textMuted)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(appearance.subtleFill, in: Capsule())
                            }

                            HStack(spacing: 8) {
                                Image(systemName: "key.fill")
                                    .font(.footnote)
                                    .foregroundStyle(appearance.accent)
                                TextField("Nhập hoặc dán mã Key...", text: $inputKey)
                                    .font(.system(.footnote, design: .monospaced).weight(.bold))
                                    .foregroundStyle(appearance.textPrimary)
                                    .textInputAutocapitalization(.characters)
                                    .autocorrectionDisabled(true)
                                Button("Dán") {
                                    if let clip = UIPasteboard.general.string {
                                        inputKey = clip.trimmingCharacters(in: .whitespacesAndNewlines)
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    }
                                }
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(appearance.accent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(appearance.accentSoft, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.border, lineWidth: 1))

                            if !engine.statusText.isEmpty {
                                Text(engine.statusText)
                                    .font(.caption)
                                    .foregroundStyle(_U01.danger)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            Button {
                                Task { await engine._ak0(inputKey) }
                            } label: {
                                HStack(spacing: 8) {
                                    if engine.isLoading {
                                        ProgressView().tint(appearance.onAccentText).scaleEffect(0.85)
                                    } else {
                                        Image(systemName: "checkmark.shield.fill")
                                    }
                                    Text(engine.isLoading ? "Đang xác thực..." : "Kích hoạt & Vào App")
                                        .font(.subheadline.weight(.bold))
                                }
                                .foregroundStyle(appearance.onAccentText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(appearance.accentGradient, in: RoundedRectangle(cornerRadius: appearance.btnRadius, style: .continuous))
                                .shadow(color: appearance.accent.opacity(0.30), radius: 14, y: 6)
                            }
                            .disabled(engine.isLoading)
                        }
                        .padding(18)
                    }

                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: appearance.innerRadius - 2, style: .continuous)
                                .fill(appearance.accentSoft)
                                .frame(width: 38, height: 38)
                            Image(systemName: "iphone")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(appearance.accent)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("MÃ THIẾT BỊ (UID)")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(appearance.textMuted)
                            Text(engine._h0)
                                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(appearance.textPrimary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Button(_u0 ? "Đã chép" : "Sao chép") {
                            UIPasteboard.general.string = engine._h0
                            _u0 = true
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { _u0 = false }
                        }
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(_u0 ? _U01.emerald : appearance.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(appearance.subtleFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(13)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 4, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 4, style: .continuous).stroke(appearance.border, lineWidth: 1))

                    VStack(spacing: 8) {
                        Button {
                            if let u = URL(string: _X0._d([26, 174, 155, 15, 254, 4, 153, 146, 250, 185, 193, 131, 160, 99, 196, 73, 30, 211, 7, 133, 190, 218, 23, 70, 36, 164, 0, 237, 125, 68])) { openURL(u) }
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "message.fill").foregroundStyle(_U01.sky)
                                Text("Mua Key / Hỗ trợ Zalo 0986946241")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(appearance.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(appearance.card, in: Capsule())
                            .overlay(Capsule().stroke(appearance.border, lineWidth: 1))
                        }
                        Text("© Bui Thai Hien")
                            .font(.caption2)
                            .foregroundStyle(appearance.textMuted.opacity(0.7))
                    }
                    .padding(.top, 6)
                }
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
        .onAppear {
            if inputKey.isEmpty && !engine._k0.isEmpty {
                inputKey = engine._k0
            }
        }
    }
}

private struct _W07: View {
    @ObservedObject var appearance: _U02
    let pkg: _V05
    let isApplied: Bool
    let isBusy: Bool
    var showTypeBadge: Bool = true
    var isGrid: Bool = false
    let onToggle: () -> Void

    var body: some View {
        let typeCol = _U01.typeColor(pkg.fileType)
        if isGrid {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 6) {
                    ZStack {
                        RoundedRectangle(cornerRadius: appearance.innerRadius - 2, style: .continuous)
                            .fill(isApplied ? appearance.accentSoft : appearance.subtleFill)
                            .frame(width: 34, height: 34)
                        Image(systemName: _U01.typeIcon(pkg.fileType))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(isApplied ? appearance.accent : appearance.textMuted)
                    }
                    Spacer(minLength: 4)
                    if showTypeBadge {
                        Text(_U01.shortTypeLabel(pkg.fileType))
                            .font(.system(size: 9.5, weight: .heavy))
                            .foregroundStyle(typeCol)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(typeCol.opacity(0.15), in: Capsule())
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(pkg.name)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(appearance.textPrimary)
                        .lineLimit(2)
                        .frame(minHeight: 30, alignment: .topLeading)
                    Text("\(pkg.targetAppName) · v\(pkg.version)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(appearance.textMuted)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
                Divider().background(appearance.border)

                HStack(spacing: 4) {
                    Text(isApplied ? "● Bật" : "Đã tắt")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(isApplied ? _U01.emerald : appearance.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 2)
                    if isBusy {
                        ProgressView().tint(appearance.accent).scaleEffect(0.78)
                    } else {
                        Toggle("", isOn: Binding(get: { isApplied }, set: { _ in onToggle() }))
                            .labelsHidden()
                            .tint(appearance.accent)
                            .scaleEffect(0.78, anchor: .trailing)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(11)
            .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous)
                    .stroke(isApplied ? appearance.accentBorder : appearance.border, lineWidth: isApplied ? 1.3 : 1)
            )
            .shadow(color: (isApplied && appearance.glowRimEnabled ? appearance.accent : Color.black).opacity(isApplied ? 0.22 : (appearance.isLight ? 0.05 : 0.14)), radius: isApplied ? 14 : 8, y: 4)
        } else {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: appearance.innerRadius - 1, style: .continuous)
                        .fill(isApplied ? appearance.accentSoft : appearance.subtleFill)
                        .frame(width: 42, height: 42)
                    Image(systemName: _U01.typeIcon(pkg.fileType))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(isApplied ? appearance.accent : appearance.textMuted)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(pkg.name)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(appearance.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.88)
                        if showTypeBadge {
                            Text(_U01.shortTypeLabel(pkg.fileType))
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(typeCol)
                                .lineLimit(1)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(typeCol.opacity(0.15), in: Capsule())
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                    HStack(spacing: 5) {
                        Text(pkg.targetAppName)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(appearance.accent)
                        Text("·").foregroundStyle(appearance.textMuted)
                        Text("v\(pkg.version)")
                            .font(.caption2)
                            .foregroundStyle(appearance.textMuted)
                        Text("·").foregroundStyle(appearance.textMuted)
                        Text(pkg.category)
                            .font(.caption2)
                            .foregroundStyle(appearance.textMuted)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 6)

                if isBusy {
                    ProgressView().tint(appearance.accent).frame(width: 48)
                } else {
                    Toggle("", isOn: Binding(get: { isApplied }, set: { _ in onToggle() }))
                        .labelsHidden()
                        .tint(appearance.accent)
                }
            }
            .padding(13)
            .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous)
                    .stroke(isApplied ? appearance.accentBorder : appearance.border, lineWidth: isApplied ? 1.3 : 1)
            )
            .shadow(color: (isApplied && appearance.glowRimEnabled ? appearance.accent : Color.black).opacity(isApplied ? 0.20 : (appearance.isLight ? 0.05 : 0.14)), radius: isApplied ? 14 : 10, y: 4)
        }
    }
}

private struct _W08: View {
    @ObservedObject var engine: _E01
    @ObservedObject var appearance: _U02
    @Environment(\.openURL) private var openURL
    let manifest: _V03
    @ObservedObject var appState: AppState
    @Binding var selectedTab: _U04

    private var mainPatches: [_V05] {
        manifest.patches.filter { !_U01.isRestorePackage($0) }
    }

    private var activePatches: [_V05] {
        mainPatches.filter { engine.appliedIDs.contains($0.id) }
    }

    private var remainingShort: String {
        guard let raw = manifest.key.expiresAt,
              let date = ISO8601DateFormatter().date(from: raw) else {
            return "∞"
        }
        let diff = date.timeIntervalSinceNow
        let days = diff > 0 ? Int(ceil(diff / 86400)) : 0
        return "\(days)d"
    }

    private var tierBadge: String {
        ((manifest.key.keyTier ?? "").lowercased() == "vip" || (manifest.key.keyType ?? "vip").lowercased() == "vip") ? "PREMIUM" : "THƯỜNG"
    }

    var body: some View {
        ZStack {
            _U14(appearance: appearance)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    // Clean Executive Header
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("EXCLUSIVE EDITION")
                                .font(.system(size: 9.5, weight: .heavy))
                                .tracking(1.8)
                                .foregroundStyle(appearance.accent)
                            HStack(spacing: 8) {
                                Text(manifest.config.serverName.isEmpty ? "NOX KING" : manifest.config.serverName)
                                    .font(.system(size: 24, weight: .black, design: .rounded))
                                    .foregroundStyle(appearance.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                                HStack(spacing: 4) {
                                    Circle().fill(_U01.emerald).frame(width: 6, height: 6)
                                    Text("Online")
                                        .font(.system(size: 9.5, weight: .heavy))
                                        .foregroundStyle(_U01.emerald)
                                }
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(_U01.emerald.opacity(0.14), in: Capsule())
                                .fixedSize(horizontal: true, vertical: false)
                            }
                        }
                        Spacer()
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            Task { await engine._ak0(engine._k0) }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(appearance.accent)
                                .frame(width: 38, height: 38)
                                .background(appearance.card, in: Circle())
                                .overlay(Circle().stroke(appearance.border, lineWidth: 1))
                        }
                    }
                    .padding(.trailing, 48)

                    // THE ONE Flagship Metallic Hero Card (Primary Focal Point)
                    _U15(appearance: appearance) {
                        VStack(spacing: 14) {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous)
                                        .fill(LinearGradient(colors: [appearance.accentSoft, appearance.cardDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(width: 46, height: 46)
                                        .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1.2))
                                    _U12(appearance: appearance, size: 22)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text("NOX KING VIP")
                                            .font(.subheadline.weight(.black))
                                            .foregroundStyle(appearance.textPrimary)
                                            .lineLimit(1)
                                        Text(tierBadge)
                                            .font(.system(size: 9, weight: .black))
                                            .tracking(0.5)
                                            .foregroundStyle(appearance.onAccentText)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 2.5)
                                            .background(appearance.accentGradient, in: Capsule())
                                            .fixedSize(horizontal: true, vertical: false)
                                    }
                                    Text("Bản quyền hoạt động · Khoá 1 thiết bị")
                                        .font(.caption)
                                        .foregroundStyle(appearance.textMuted)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                            }

                            // Unified Recessed 3-Column Metric Bar
                            HStack(spacing: 0) {
                                heroMetricCell(value: "\(activePatches.count)", label: "Đang bật", color: appearance.accent)
                                Rectangle().fill(appearance.border).frame(width: 0.8, height: 28)
                                heroMetricCell(value: "\(mainPatches.count)", label: "Tổng gói", color: appearance.textPrimary)
                                Rectangle().fill(appearance.border).frame(width: 0.8, height: 28)
                                heroMetricCell(value: remainingShort, label: "Hạn Key", color: _U01.emerald)
                            }
                            .padding(.vertical, 8)
                            .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.border, lineWidth: 0.8))
                        }
                        .padding(16)
                        .background(
                            ZStack {
                                LinearGradient(
                                    colors: appearance.isLight
                                        ? [Color.white, Color(red: 0.945, green: 0.961, blue: 0.988)]
                                        : [Color(red: 0.094, green: 0.110, blue: 0.165), Color(red: 0.039, green: 0.047, blue: 0.075)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                RadialGradient(
                                    colors: [appearance.accent.opacity(appearance.isLight ? 0.16 : 0.22), Color.clear],
                                    center: .topTrailing,
                                    startRadius: 6,
                                    endRadius: 150
                                )
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 86, weight: .bold))
                                    .foregroundStyle(appearance.accent.opacity(0.055))
                                    .rotationEffect(.degrees(-10))
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                                    .offset(x: 10, y: 6)
                            }
                        )
                        .clipShape(RoundedRectangle(cornerRadius: appearance.cardRadius, style: .continuous))
                    }

                    // Quiet Dual Quick Actions
                    HStack(spacing: 9) {
                        Button { selectedTab = .features } label: {
                            HStack(spacing: 9) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: appearance.innerRadius - 2, style: .continuous)
                                        .fill(appearance.accentSoft)
                                        .frame(width: 34, height: 34)
                                    Image(systemName: "bolt.fill")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(appearance.accent)
                                }
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Kho chức năng")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(appearance.textPrimary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                    Text("Mở nhanh")
                                        .font(.caption2)
                                        .foregroundStyle(appearance.textMuted)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(11)
                            .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 4, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 4, style: .continuous).stroke(appearance.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        Button {
                            Task { await engine.disableAllApplied(appState: appState) }
                        } label: {
                            HStack(spacing: 9) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: appearance.innerRadius - 2, style: .continuous)
                                        .fill(_U01.danger.opacity(0.14))
                                        .frame(width: 34, height: 34)
                                    Image(systemName: "power")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(_U01.danger)
                                }
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Tắt tất cả")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(appearance.textPrimary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                    Text("Về bản gốc")
                                        .font(.caption2)
                                        .foregroundStyle(appearance.textMuted)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(11)
                            .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 4, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 4, style: .continuous).stroke(appearance.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    // Active Section Header
                    HStack {
                        Text("ĐANG BẬT (\(activePatches.count))")
                            .font(.caption2.weight(.heavy))
                            .tracking(1.1)
                            .foregroundStyle(appearance.textMuted)
                        Spacer()
                        Button("Xem tất cả →") { selectedTab = .features }
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(appearance.accent)
                    }
                    .padding(.top, 2)

                    // Unified Grouped Active Card (Clean iOS Control Center style)
                    if activePatches.isEmpty {
                        VStack(spacing: 9) {
                            ZStack {
                                RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous)
                                    .fill(appearance.accentSoft)
                                    .frame(width: 40, height: 40)
                                Image(systemName: "sparkles")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(appearance.accent)
                            }
                            VStack(spacing: 3) {
                                Text("Chưa bật chức năng nào")
                                    .font(.footnote.weight(.heavy))
                                    .foregroundStyle(appearance.textPrimary)
                                Text("Mở Kho chức năng để chọn và kích hoạt gói của bạn.")
                                    .font(.caption2)
                                    .foregroundStyle(appearance.textMuted)
                                    .multilineTextAlignment(.center)
                            }
                            Button {
                                selectedTab = .features
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "bolt.fill")
                                    Text("Mở Kho chức năng")
                                }
                                .font(.caption.weight(.heavy))
                                .foregroundStyle(appearance.onAccentText)
                                .padding(.horizontal, 15)
                                .padding(.vertical, 8)
                                .background(appearance.accentGradient, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(16)
                        .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(activePatches.enumerated()), id: \.element.id) { idx, pkg in
                                if idx > 0 {
                                    Rectangle()
                                        .fill(appearance.border)
                                        .frame(height: 0.7)
                                        .padding(.leading, 62)
                                }
                                HStack(spacing: 11) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: appearance.innerRadius - 2, style: .continuous)
                                            .fill(appearance.accentSoft)
                                            .frame(width: 36, height: 36)
                                        Image(systemName: _U01.typeIcon(pkg.fileType))
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(appearance.accent)
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(pkg.name)
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(appearance.textPrimary)
                                                .lineLimit(1)
                                            let col = _U01.typeColor(pkg.fileType)
                                            Text(_U01.shortTypeLabel(pkg.fileType))
                                                .font(.system(size: 9, weight: .heavy))
                                                .foregroundStyle(col)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 1.5)
                                                .background(col.opacity(0.16), in: Capsule())
                                                .fixedSize(horizontal: true, vertical: false)
                                        }
                                        Text("\(pkg.targetAppName) · v\(pkg.version)")
                                            .font(.caption2)
                                            .foregroundStyle(appearance.textMuted)
                                            .lineLimit(1)
                                    }
                                    Spacer(minLength: 4)
                                    if engine.busyID == pkg.id {
                                        ProgressView().tint(appearance.accent).scaleEffect(0.8)
                                    } else {
                                        Toggle("", isOn: Binding(get: { true }, set: { _ in
                                            Task { await engine.togglePackage(pkg, appState: appState) }
                                        }))
                                        .labelsHidden()
                                        .tint(appearance.accent)
                                        .scaleEffect(0.86, anchor: .trailing)
                                    }
                                }
                                .padding(.horizontal, 13)
                                .padding(.vertical, 10)
                            }
                        }
                        .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    }

                    let noteText = (manifest.config.announcement ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    if !noteText.isEmpty {
                        HStack(alignment: .top, spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: appearance.innerRadius - 2, style: .continuous)
                                    .fill(appearance.accentSoft)
                                    .frame(width: 34, height: 34)
                                Image(systemName: "megaphone.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(appearance.accent)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Thông báo từ Bui Thai Hien")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(appearance.textPrimary)
                                Text(noteText)
                                    .font(.caption2)
                                    .foregroundStyle(appearance.textMuted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(13)
                        .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 4, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 4, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    }

                    // Unified 1-Row System Telemetry Bar
                    HStack(spacing: 0) {
                        telemetryCell(label: "Server", value: "● Ổn định", color: _U01.emerald)
                        Rectangle().fill(appearance.border).frame(width: 0.8, height: 26)
                        telemetryCell(label: "Phiên bản", value: "v\(_E01.ipaVersion)", color: appearance.accent)
                        Rectangle().fill(appearance.border).frame(width: 0.8, height: 26)
                        telemetryCell(label: "Bảo mật", value: "TLS · 1 máy", color: _U01.sky)
                    }
                    .padding(.vertical, 10)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.innerRadius + 2, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius + 2, style: .continuous).stroke(appearance.border, lineWidth: 1))

                    // Compact Executive Support & Guides Strip (Full Concierge Card on Hướng dẫn tab)
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: appearance.innerRadius - 3, style: .continuous)
                                .fill(appearance.accentSoft)
                                .frame(width: 34, height: 34)
                            Image(systemName: "headphones")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(appearance.accent)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Hỗ trợ VIP & Hướng dẫn")
                                .font(.caption.weight(.heavy))
                                .foregroundStyle(appearance.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                            Text("Admin Bui Thai Hien · 24/7")
                                .font(.system(size: 10))
                                .foregroundStyle(appearance.textMuted)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        HStack(spacing: 6) {
                            Button("Hướng dẫn") { selectedTab = .guides }
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(appearance.textPrimary)
                                .lineLimit(1)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(appearance.subtleFill, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(appearance.border, lineWidth: 0.8))
                                .buttonStyle(.plain)

                            Button("Zalo") {
                                let target = manifest.config.supportChannels.first?.url ?? _X0._d([227, 225, 48, 250, 115, 94, 148, 172, 176, 223, 2, 91, 178, 19, 222, 170, 38, 120, 170, 27, 14, 72, 125, 115, 9, 24, 54, 144, 172, 160])
                                if let u = URL(string: target) { openURL(u) }
                            }
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(appearance.onAccentText)
                            .lineLimit(1)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(appearance.accentGradient, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            .buttonStyle(.plain)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 10)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.innerRadius + 2, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius + 2, style: .continuous).stroke(appearance.border, lineWidth: 1))
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, appearance.dock == .native ? 24 : 102)
            }
        }
    }

    private func heroMetricCell(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.subheadline.weight(.black))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(appearance.textMuted)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private func telemetryCell(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(appearance.textMuted)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 4)
    }
}

private struct _W09: View {
    @ObservedObject var engine: _E01
    @ObservedObject var appearance: _U02
    let manifest: _V03
    @ObservedObject var appState: AppState

    @State private var showFeatureMenu = false

    private var nonRestorePatches: [_V05] {
        manifest.patches.filter { !_U01.isRestorePackage($0) }
    }

    var body: some View {
        ZStack {
            _U14(appearance: appearance)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .center, spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Chức năng")
                                .font(.system(size: 24, weight: .black, design: .rounded))
                                .foregroundStyle(appearance.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text("NOX KING · Hệ thống độc quyền")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(appearance.textMuted)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 8)
                        Text("v" + _E01.ipaVersion)
                            .font(.system(size: 11, weight: .heavy, design: .monospaced))
                            .foregroundStyle(appearance.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(appearance.accentSoft, in: Capsule())
                            .overlay(Capsule().stroke(appearance.accentBorder, lineWidth: 1))
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.trailing, 48)

                    // Vault Portal Card (hides all feature categories outside until Mở Menu Chức Năng is tapped)
                    _U15(appearance: appearance, cornerRadius: appearance.cardRadius + 2) {
                        VStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(appearance.accentSoft)
                                    .frame(width: 92, height: 92)
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .fill(appearance.accentGradient)
                                    .frame(width: 68, height: 68)
                                    .shadow(color: appearance.accent.opacity(0.42), radius: 18, y: 6)
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 28, weight: .black))
                                    .foregroundStyle(appearance.onAccentText)
                            }
                            .padding(.top, 4)

                            VStack(spacing: 6) {
                                HStack(spacing: 5) {
                                    Circle()
                                        .fill(appearance.accent)
                                        .frame(width: 6, height: 6)
                                    Text("PRIVATE CONTROL HUB")
                                        .font(.system(size: 10, weight: .heavy))
                                        .tracking(1.1)
                                        .foregroundStyle(appearance.accent)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 4)
                                .background(appearance.accentSoft, in: Capsule())
                                .overlay(Capsule().stroke(appearance.accentBorder, lineWidth: 0.8))

                                Text("Không Gian Chức Năng")
                                    .font(.system(size: 20, weight: .black, design: .rounded))
                                    .foregroundStyle(appearance.textPrimary)
                                    .padding(.top, 2)

                                Text("Toàn bộ tính năng đã được bảo vệ bên trong. Chạm bên dưới để mở bảng điều khiển chuyên biệt.")
                                    .font(.caption)
                                    .foregroundStyle(appearance.textMuted)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 8)
                            }

                            HStack(spacing: 10) {
                                VStack(spacing: 2) {
                                    Text(String(nonRestorePatches.count))
                                        .font(.system(size: 18, weight: .black, design: .rounded))
                                        .foregroundStyle(appearance.textPrimary)
                                    Text("Gói khả dụng")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(appearance.textMuted)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.border, lineWidth: 1))

                                VStack(spacing: 2) {
                                    Text(String(engine.appliedIDs.count))
                                        .font(.system(size: 18, weight: .black, design: .rounded))
                                        .foregroundStyle(appearance.accent)
                                    Text("Đang kích hoạt")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(appearance.textMuted)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.border, lineWidth: 1))
                            }

                            Button {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                showFeatureMenu = true
                            } label: {
                                HStack(spacing: 8) {
                                    Text("Mở Menu Chức Năng")
                                        .font(.subheadline.weight(.black))
                                    Image(systemName: "arrow.right")
                                        .font(.subheadline.weight(.black))
                                }
                                .foregroundStyle(appearance.onAccentText)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(appearance.accentGradient, in: RoundedRectangle(cornerRadius: appearance.btnRadius, style: .continuous))
                                .shadow(color: appearance.accent.opacity(0.35), radius: 14, y: 5)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(18)
                    }

                    // NK_W09_LAUNCH_ANCHOR
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, appearance.dock == .native ? 28 : 108)
            }
        }
        .fullScreenCover(isPresented: $showFeatureMenu) {
            _W16(engine: engine, appearance: appearance, manifest: manifest, appState: appState)
        }
    }
}

private struct _W16: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var engine: _E01
    @ObservedObject var appearance: _U02
    let manifest: _V03
    @ObservedObject var appState: AppState

    @State private var menuTab = 0
    @State private var selectedFileType = "all"
    @State private var searchText = ""
    @State private var passwordInput = ""

    private let gridColumns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    private let tabs: [(id: Int, title: String, icon: String)] = [
        (0, "Tất cả", "square.grid.2x2.fill"),
        (1, "Aim", "scope"),
        (2, "Mod", "sparkles"),
        (3, "ĐV Người", "person.fill.viewfinder"),
        (4, "ĐV Súng", "target")
    ]

    private func titleForTab(_ t: Int) -> String {
        switch t {
        case 1: return "Aim"
        case 2: return "Mod"
        case 3: return "Định vị người"
        case 4: return "Định vị súng"
        default: return "Tất cả chức năng"
        }
    }

    private var nonRestorePatches: [_V05] {
        manifest.patches.filter { !_U01.isRestorePackage($0) }
    }

    private var availableTypes: [(String, String)] {
        var list: [(String, String)] = [("all", "Tất cả")]
        let order = ["vip", "sinh_ton", "phong", "tu_chien"]
        for code in order {
            if nonRestorePatches.contains(where: { ($0.fileType ?? "vip").lowercased() == code }) {
                list.append((code, _U01.shortTypeLabel(code)))
            }
        }
        return list
    }

    private func explicitMenuTab(_ cat: String) -> Int? {
        switch cat {
        case "aim": return 1
        case "mod": return 2
        case "định vị người", "dinh vi nguoi": return 3
        case "định vị súng", "dinh vi sung": return 4
        default: return nil
        }
    }

    private func matchesMenuTab(_ pkg: _V05, tab: Int) -> Bool {
        if tab == 0 { return true }
        let cat = pkg.category.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let assigned = explicitMenuTab(cat) {
            return assigned == tab
        }
        let hay = (cat + " " + pkg.name.lowercased() + " " + (pkg.description ?? "").lowercased())
        switch tab {
        case 1:
            return hay.contains("aim") || hay.contains("headshot") || hay.contains("kéo tâm") || hay.contains("keo tam") || hay.contains("bám đầu") || hay.contains("bam dau") || hay.contains("dpi") || hay.contains("nhạy")
        case 2:
            return hay.contains("mod") || hay.contains("skin") || hay.contains("fps") || hay.contains("giao diện") || hay.contains("tối ưu") || hay.contains("hiệu ứng")
        case 3:
            return hay.contains("định vị người") || hay.contains("dinh vi nguoi") || hay.contains("nhân vật") || hay.contains("nhan vat") || hay.contains("antena") || hay.contains("ăng ten") || hay.contains("ang ten") || hay.contains("esp")
        case 4:
            return hay.contains("định vị súng") || hay.contains("dinh vi sung") || hay.contains("súng") || hay.contains("sung") || hay.contains("vũ khí") || hay.contains("vu khi") || hay.contains("gun")
        default:
            return true
        }
    }

    private func filteredForTab(_ tab: Int) -> [_V05] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return nonRestorePatches.filter { pkg in
            guard matchesMenuTab(pkg, tab: tab) else { return false }
            if selectedFileType != "all" && (pkg.fileType ?? "vip").lowercased() != selectedFileType {
                return false
            }
            if !q.isEmpty {
                let hay = pkg.name.lowercased() + " " + pkg.category.lowercased() + " " + pkg.targetAppName.lowercased()
                if !hay.contains(q) { return false }
            }
            return true
        }
    }

    @ViewBuilder
    private func tabContentView(for tab: Int) -> some View {
        let items = filteredForTab(tab)
        let title = titleForTab(tab)
        ZStack {
            _U14(appearance: appearance)

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        dismiss()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 13, weight: .bold))
                            Text("Đóng")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .foregroundStyle(appearance.textPrimary)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(appearance.card, in: Capsule())
                        .overlay(Capsule().stroke(appearance.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(title)
                            .font(.system(size: 16, weight: .black, design: .rounded))
                            .foregroundStyle(appearance.textPrimary)
                            .lineLimit(1)
                        Text(String(items.count) + " mục · " + String(engine.appliedIDs.count) + " đang bật")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(appearance.textMuted)
                    }

                    Spacer(minLength: 4)

                    Button {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            appearance.featureGridMode.toggle()
                        }
                    } label: {
                        Image(systemName: appearance.featureGridMode ? "list.bullet" : "square.grid.2x2.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(appearance.accent)
                            .frame(width: 34, height: 34)
                            .background(appearance.card, in: Circle())
                            .overlay(Circle().stroke(appearance.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 8)

                if let toast = engine.topToast {
                    HStack(spacing: 8) {
                        Image(systemName: toast.kind == .error ? "exclamationmark.triangle.fill" : (toast.kind == .enabled ? "checkmark.circle.fill" : "bolt.fill"))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(toast.kind == .error ? _U01.danger : (toast.kind == .enabled ? _U01.emerald : appearance.accent))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(toast.title)
                                .font(.caption.weight(.black))
                                .foregroundStyle(appearance.textPrimary)
                                .lineLimit(1)
                            Text(toast.message)
                                .font(.caption2)
                                .foregroundStyle(appearance.textMuted)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 4)
                        Button { engine.dismissTopToast() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(appearance.textMuted)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 9)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6)
                }

                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(appearance.accent)
                    TextField("Tìm trong " + title + "...", text: $searchText)
                        .font(.footnote)
                        .foregroundStyle(appearance.textPrimary)
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(appearance.textMuted)
                        }
                    }
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.border, lineWidth: 1))
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

                if availableTypes.count > 1 {
                    HStack(spacing: 4) {
                        ForEach(availableTypes, id: \.0) { item in
                            let active = selectedFileType == item.0
                            Button {
                                withAnimation(.easeInOut(duration: 0.16)) { selectedFileType = item.0 }
                            } label: {
                                Text(item.1)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(active ? appearance.accent : appearance.textMuted)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                                    .frame(maxWidth: .infinity)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 7)
                                    .background(active ? appearance.accentSoft : Color.clear, in: RoundedRectangle(cornerRadius: appearance.innerRadius - 2, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius - 2, style: .continuous).stroke(active ? appearance.accentBorder : Color.clear, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.innerRadius + 2, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius + 2, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        if items.isEmpty {
                            VStack(spacing: 6) {
                                Image(systemName: "tray")
                                    .font(.system(size: 24, weight: .semibold))
                                    .foregroundStyle(appearance.textMuted)
                                Text("Chưa có gói nào trong mục " + title)
                                    .font(.footnote.weight(.bold))
                                    .foregroundStyle(appearance.textPrimary)
                                Text("Admin chọn Danh mục tương ứng khi tải gói lên để tự hiển thị tại đây.")
                                    .font(.caption2)
                                    .foregroundStyle(appearance.textMuted)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(26)
                            .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous).stroke(appearance.border, lineWidth: 1))
                        } else if appearance.featureGridMode {
                            LazyVGrid(columns: gridColumns, spacing: 10) {
                                ForEach(items) { pkg in
                                    _W07(
                                        appearance: appearance,
                                        pkg: pkg,
                                        isApplied: engine.appliedIDs.contains(pkg.id),
                                        isBusy: engine.busyID == pkg.id,
                                        isGrid: true
                                    ) {
                                        Task { await engine.togglePackage(pkg, appState: appState) }
                                    }
                                }
                            }
                        } else {
                            VStack(spacing: 10) {
                                ForEach(items) { pkg in
                                    _W07(
                                        appearance: appearance,
                                        pkg: pkg,
                                        isApplied: engine.appliedIDs.contains(pkg.id),
                                        isBusy: engine.busyID == pkg.id,
                                        isGrid: false
                                    ) {
                                        Task { await engine.togglePackage(pkg, appState: appState) }
                                    }
                                }
                            }
                        }
                    }
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, appearance.dock == .native ? 24 : 102)
                }
            }
        }
    }

    var body: some View {
        Group {
            if appearance.dock == .native {
                TabView(selection: $menuTab) {
                    ForEach(tabs, id: \.id) { item in
                        tabContentView(for: item.id)
                            .tag(item.id)
                            .tabItem { Label(item.title, systemImage: item.icon) }
                    }
                }
                .tint(appearance.accent)
            } else {
                ZStack(alignment: .bottom) {
                    tabContentView(for: menuTab)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    let isPill = appearance.dock == .pill
                    let dockRadius: CGFloat = isPill ? 32 : 26
                    HStack(spacing: 4) {
                        ForEach(tabs, id: \.id) { item in
                            let isSelected = menuTab == item.id
                            Button {
                                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                                    menuTab = item.id
                                }
                            } label: {
                                VStack(spacing: 3) {
                                    Image(systemName: item.icon)
                                        .font(.system(size: 16, weight: .semibold))
                                    Text(item.title)
                                        .font(.system(size: 9.0, weight: .bold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.68)
                                }
                                .foregroundStyle(isSelected ? (isPill ? appearance.onAccentText : appearance.accent) : appearance.textMuted)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 2)
                                .background(
                                    Group {
                                        if isSelected && isPill {
                                            Capsule().fill(appearance.accentGradient)
                                        } else if isSelected {
                                            RoundedRectangle(cornerRadius: 20, style: .continuous).fill(appearance.accentSoft)
                                        } else {
                                            Color.clear
                                        }
                                    }
                                )
                                .overlay(
                                    Group {
                                        if isSelected && !isPill {
                                            RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1)
                                        }
                                    }
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(5)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: dockRadius, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: dockRadius, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    .shadow(color: appearance.isLight ? Color.black.opacity(0.08) : Color.black.opacity(0.32), radius: 16, y: 6)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
                }
            }
        }
        .preferredColorScheme(appearance.isLight ? .light : .dark)
        .alert("Nhập mật khẩu gói", isPresented: Binding(
            get: { engine.passwordPromptPackage != nil },
            set: { if !$0 { engine.passwordPromptPackage = nil; passwordInput = "" } }
        )) {
            SecureField("Mật khẩu gói chức năng", text: $passwordInput)
            Button("Huỷ", role: .cancel) {
                engine.passwordPromptPackage = nil
                passwordInput = ""
            }
            Button("Xác nhận") {
                if let pkg = engine.passwordPromptPackage {
                    let pw = passwordInput
                    engine.passwordPromptPackage = nil
                    passwordInput = ""
                    Task { await engine.togglePackage(pkg, password: pw, forceApply: true, appState: appState) }
                }
            }
        } message: {
            Text(engine.passwordPromptPackage?.name ?? "")
        }
    }
}

private struct _W17: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var engine: _E01
    @ObservedObject var appearance: _U02
    let manifest: _V03
    @State private var isSyncing = false

    private var creditsList: [_V08] {
        if let list = manifest.config.aboutCredits, !list.isEmpty {
            return list
        }
        return [
            _V08(id: "d1", name: manifest.config.serverName, role: "Hệ thống NOX KING v" + _E01.ipaVersion, url: "")
        ]
    }

    private var guidesDestView: some View {
        List {
            if manifest.config.guides.isEmpty {
                Text("Chưa có bài hướng dẫn nào từ Admin.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(manifest.config.guides) { g in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(g.title)
                            .font(.headline)
                        if !g.summary.isEmpty {
                            Text(g.summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        ForEach(Array(g.steps.enumerated()), id: \.offset) { idx, st in
                            Text(String(idx + 1) + ". " + st)
                                .font(.subheadline)
                        }
                        if !g.videoUrl.isEmpty, let u = URL(string: g.videoUrl) {
                            Link(destination: u) {
                                Label("Xem video hướng dẫn", systemImage: "play.rectangle.fill")
                                    .font(.caption.weight(.bold))
                            }
                            .padding(.top, 2)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Hướng dẫn")
    }

    @ViewBuilder
    private func linkRow(title: String, subtitle: String, urlStr: String) -> some View {
        if !urlStr.isEmpty, let u = URL(string: urlStr) {
            Link(destination: u) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(appearance.accent)
                        if !subtitle.isEmpty {
                            Text(subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(appearance.accent)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(appearance.accent)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var aboutDestView: some View {
        List {
            if !manifest.config.supportChannels.isEmpty {
                Section("Mạng Xã Hội") {
                    ForEach(manifest.config.supportChannels) { ch in
                        linkRow(title: ch.title, subtitle: ch.subtitle, urlStr: ch.url)
                    }
                }
            }
            Section("Giới thiệu & Ghi công") {
                ForEach(creditsList) { item in
                    linkRow(title: item.name, subtitle: item.role, urlStr: item.url)
                }
            }
        }
        .navigationTitle("Giới thiệu " + manifest.config.serverName)
    }

    private var backendDisplayLabel: String {
        let v = AppInfo.versionTuple
        if v.major == 27 || (v.major == 26 && (v.minor > 6 || (v.minor == 6 && v.patch >= 2))) { return "worse_query" }
        if v.major == 26 { return "bad_query" }
        if v.major == 18 && (v.minor > 7 || (v.minor == 7 && v.patch >= 2)) { return "AirLift" }
        if v.major == 17 || v.major == 18 { return "kernel" }
        if v.major == 15 || v.major == 16 { return "MHA" }
        return "Tiêu chuẩn"
    }

    private var appGroupDisplayLabel: String {
        if let g = Bundle.main.infoDictionary?["AppGroupID"] as? String, !g.isEmpty { return g }
        return Bundle.main.bundleIdentifier ?? "Tiêu chuẩn"
    }

    private func verifiedRow(_ title: String, _ detail: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.semibold))
            Spacer(minLength: 10)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 13) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(appearance.accentGradient)
                                .frame(width: 46, height: 46)
                            Image(systemName: "crown.fill")
                                .font(.system(size: 20, weight: .black))
                                .foregroundStyle(appearance.onAccentText)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(manifest.config.serverName)
                                .font(.headline.weight(.bold))
                            Text("v" + _E01.ipaVersion)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)

                    NavigationLink(destination: _W19(engine: engine, appearance: appearance)) {
                        Text("AirLift / pairing")
                            .font(.subheadline.weight(.semibold))
                    }
                    verifiedRow("Model phần cứng", AppInfo.hardwareDisplayName)
                    verifiedRow("Phiên bản iOS", AppInfo.osVersion + " (" + AppInfo.osBuild + ")")
                    verifiedRow("Backend truy cập", backendDisplayLabel)
                    verifiedRow("App Group", appGroupDisplayLabel)
                }

                Section("Tuỳ chỉnh & Trợ giúp") {
                    NavigationLink(destination: _W18(appearance: appearance)) {
                        HStack {
                            Label("Giao diện & Âm thanh", systemImage: "paintpalette.fill")
                            Spacer()
                            Text(appearance.style.title)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    NavigationLink(destination: guidesDestView) {
                        Label("Hướng dẫn", systemImage: "book.fill")
                    }
                    NavigationLink(destination: aboutDestView) {
                        Label("Giới thiệu " + manifest.config.serverName, systemImage: "info.circle.fill")
                    }
                }

                Section {
                    HStack {
                        Text("Phiên bản hiện tại")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("Được hỗ trợ")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(_U01.emerald)
                    }
                    verifiedRow("iOS 15", "15.0–15.7.x (MHA container mode)")
                    verifiedRow("iOS 16", "16.0–16.7.x (MHA / TrollStore)")
                    verifiedRow("iOS 17", "17.0–17.7.x")
                    verifiedRow("iOS 18", "18.0–18.7.1 · 18.7.2–18.7.10 (AirLift)")
                    VStack(alignment: .leading, spacing: 3) {
                        Text("iOS 26")
                            .font(.subheadline.weight(.semibold))
                        Text("26.0–26.6.1 · 26.6.2–26.7.2 · 26.7.3+ (AirLift)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                    verifiedRow("iOS 27", "27.0–27.2.1")
                    verifiedRow("iOS 27.3", "27.3.0 beta 1 · 24C5037i")
                } header: {
                    Text("Phiên bản đã xác minh")
                } footer: {
                    Text("Phạm vi: iOS 15.0–15.7.x (MHA), 17.0–17.7.x và 18.0–18.7.1 (kernel), 18.7.2–18.7.10 (AirLift giới hạn; pairing + LocalDevVPN), 26.0–26.6.1 (bad_query), 26.6.2–26.7.2 và 27.0–27.2.1 (worse_query; cần App Group, không cần pairing). iOS 27.3.0 chỉ hỗ trợ beta 1, build 24C5037i; không hỗ trợ build mới hơn hoặc không xác định.")
                }
            }
            .navigationTitle("Cài đặt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        guard !isSyncing, !engine._k0.isEmpty else { return }
                        isSyncing = true
                        let k = engine._k0
                        Task {
                            await engine._ak0(k)
                            await MainActor.run { isSyncing = false }
                        }
                    } label: {
                        if isSyncing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.subheadline.weight(.bold))
                        }
                    }
                    .disabled(isSyncing)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
        .tint(appearance.accent)
        .preferredColorScheme(appearance.isLight ? .light : .dark)
    }
}
private struct _W18: View {
    @ObservedObject var appearance: _U02
    @State private var showPhotoPicker = false
    private let specColumns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    var body: some View {
        ZStack {
            _U14(appearance: appearance)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    // Flagship Appearance, Wallpaper, Motion & Sound Studio
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: appearance.innerRadius - 3, style: .continuous)
                                    .fill(appearance.accentSoft)
                                    .frame(width: 34, height: 34)
                                Image(systemName: "paintpalette.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(appearance.accent)
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Tuỳ chỉnh Giao diện & Âm thanh")
                                    .font(.footnote.weight(.black))
                                    .foregroundStyle(appearance.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.84)
                                Text("Lưu tự động · Đổi trực tiếp")
                                    .font(.system(size: 10))
                                    .foregroundStyle(appearance.textMuted)
                            }
                            Spacer(minLength: 0)
                        }

                        // 1. Theme Swatches in Segmented Tray
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("CHỦ ĐỀ NỀN")
                                    .font(.system(size: 9.5, weight: .heavy))
                                    .tracking(1.1)
                                    .foregroundStyle(appearance.textMuted)
                                Spacer()
                                Text(appearance.style.title)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(appearance.accent)
                            }
                            HStack(spacing: 4) {
                                ForEach(_U05.allCases) { preset in
                                    let active = appearance.style == preset
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) { appearance.style = preset }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Circle()
                                                .fill(preset.swatchColor)
                                                .frame(width: 9, height: 9)
                                                .overlay(Circle().stroke(Color.white.opacity(0.32), lineWidth: 0.8))
                                            Text(preset.title)
                                                .font(.system(size: 10.5, weight: .bold))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.74)
                                        }
                                        .foregroundStyle(active ? appearance.accent : appearance.textMuted)
                                        .frame(maxWidth: .infinity)
                                        .padding(.horizontal, 4)
                                        .padding(.vertical, 7)
                                        .background(active ? appearance.accentSoft : Color.clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(active ? appearance.accentBorder : Color.clear, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(4)
                            .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(appearance.border, lineWidth: 0.8))
                        }

                        // 2. Accent Orbs with Active Checkmark
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("MÀU NHẤN")
                                    .font(.system(size: 9.5, weight: .heavy))
                                    .tracking(1.1)
                                    .foregroundStyle(appearance.textMuted)
                                Spacer()
                                Text(appearance.accentPreset.displayName)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(appearance.accent)
                            }
                            HStack(spacing: 6) {
                                ForEach(_U06.allCases) { acc in
                                    let active = appearance.accentPreset == acc
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) { appearance.accentPreset = acc }
                                    } label: {
                                        ZStack {
                                            Circle()
                                                .fill(LinearGradient(colors: [acc.color, acc.secondaryColor], startPoint: .topLeading, endPoint: .bottomTrailing))
                                                .frame(width: 22, height: 22)
                                                .shadow(color: acc.color.opacity(0.45), radius: 5, y: 2)
                                            if active {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 9.5, weight: .black))
                                                    .foregroundStyle(acc.onAccentText)
                                            }
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 7)
                                        .background(active ? acc.color.opacity(0.18) : appearance.cardDeep, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(active ? acc.color : appearance.border, lineWidth: active ? 1.4 : 0.8))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Divider().background(appearance.border)

                        // 3. Custom Wallpaper Presets + Photo Library Picker
                        VStack(alignment: .leading, spacing: 7) {
                            HStack {
                                Label("ẢNH NỀN", systemImage: "photo.on.rectangle.angled")
                                    .font(.system(size: 9.5, weight: .heavy))
                                    .tracking(1.0)
                                    .foregroundStyle(appearance.textMuted)
                                Spacer()
                                Button("+ Chọn từ Ảnh") {
                                    showPhotoPicker = true
                                }
                                .font(.caption2.weight(.heavy))
                                .foregroundStyle(appearance.accent)
                            }
                            HStack(spacing: 4) {
                                ForEach([_U13.none, .nebula, .cyber, .silk]) { wp in
                                    let active = appearance.wallpaper == wp
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) { appearance.wallpaper = wp }
                                    } label: {
                                        Text(wp.title)
                                            .font(.system(size: 10.5, weight: .bold))
                                            .foregroundStyle(active ? appearance.accent : appearance.textMuted)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.72)
                                            .frame(maxWidth: .infinity)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 7)
                                            .background(active ? appearance.accentSoft : Color.clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(active ? appearance.accentBorder : Color.clear, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(4)
                            .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(appearance.border, lineWidth: 0.8))

                            if appearance.customWallpaperImage != nil {
                                HStack(spacing: 8) {
                                    Text("Độ mờ nền")
                                        .font(.caption2)
                                        .foregroundStyle(appearance.textMuted)
                                    Slider(value: $appearance.wallpaperDim, in: 0.2...0.85)
                                        .tint(appearance.accent)
                                    Button("Xoá ảnh") {
                                        appearance.clearCustomWallpaper()
                                    }
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(_U01.danger)
                                }
                            }
                        }

                        Divider().background(appearance.border)

                        // 4. Motion Toggles + Dock + Radius + Logo
                        VStack(spacing: 8) {
                            Toggle(isOn: $appearance.auroraEnabled) {
                                Label("Hiệu ứng nền Aurora động", systemImage: "sparkles")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(appearance.textPrimary)
                            }
                            .tint(appearance.accent)

                            Toggle(isOn: $appearance.glowRimEnabled) {
                                Label("Viền phát sáng xoay động", systemImage: "circle.dashed")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(appearance.textPrimary)
                            }
                            .tint(appearance.accent)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("THANH DOCK · BO GÓC · LOGO")
                                .font(.system(size: 9.5, weight: .heavy))
                                .tracking(1.0)
                                .foregroundStyle(appearance.textMuted)

                            HStack(spacing: 4) {
                                ForEach(_U07.allCases) { d in
                                    let active = appearance.dock == d
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) { appearance.dock = d }
                                    } label: {
                                        Text(d.title)
                                            .font(.caption2.weight(.bold))
                                            .foregroundStyle(active ? appearance.accent : appearance.textMuted)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.76)
                                            .frame(maxWidth: .infinity)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 7)
                                            .background(active ? appearance.accentSoft : Color.clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(active ? appearance.accentBorder : Color.clear, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(4)
                            .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(appearance.border, lineWidth: 0.8))

                            HStack(spacing: 4) {
                                ForEach(_U10.allCases) { rad in
                                    let active = appearance.radiusPreset == rad
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) { appearance.radiusPreset = rad }
                                    } label: {
                                        Text(rad.title)
                                            .font(.system(size: 10.5, weight: .bold))
                                            .foregroundStyle(active ? appearance.accent : appearance.textMuted)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.76)
                                            .frame(maxWidth: .infinity)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 6)
                                            .background(active ? appearance.accentSoft : Color.clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(active ? appearance.accentBorder : Color.clear, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(4)
                            .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(appearance.border, lineWidth: 0.8))

                            HStack(spacing: 4) {
                                ForEach(_U11.allCases) { lg in
                                    let active = appearance.logoStyle == lg
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) { appearance.logoStyle = lg }
                                    } label: {
                                        Text(lg.title)
                                            .font(.system(size: 10.5, weight: .bold))
                                            .foregroundStyle(active ? appearance.accent : appearance.textMuted)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.76)
                                            .frame(maxWidth: .infinity)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 6)
                                            .background(active ? appearance.accentSoft : Color.clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(active ? appearance.accentBorder : Color.clear, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(4)
                            .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(appearance.border, lineWidth: 0.8))
                        }

                        Divider().background(appearance.border)

                        // 5. Dedicated 2x2 Sound & Haptic Selector Cards
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Label("ÂM THANH & RUNG BẬT / TẮT", systemImage: "speaker.wave.2.fill")
                                    .font(.system(size: 9.5, weight: .heavy))
                                    .tracking(1.0)
                                    .foregroundStyle(appearance.textMuted)
                                Spacer()
                                Text("Bấm nghe thử")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(appearance.accent)
                            }
                            LazyVGrid(columns: specColumns, spacing: 7) {
                                ForEach(_U09.allCases) { snd in
                                    let active = appearance.sound == snd
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.16)) { appearance.sound = snd }
                                        _U08.play(kind: .enabled, preset: snd)
                                    } label: {
                                        HStack(spacing: 8) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .fill(active ? AnyShapeStyle(appearance.accentGradient) : AnyShapeStyle(appearance.subtleFill))
                                                    .frame(width: 28, height: 28)
                                                Image(systemName: snd.icon)
                                                    .font(.system(size: 12, weight: .bold))
                                                    .foregroundStyle(active ? appearance.onAccentText : appearance.textMuted)
                                            }
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(snd.title)
                                                    .font(.caption.weight(.heavy))
                                                    .foregroundStyle(active ? appearance.accent : appearance.textPrimary)
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.8)
                                                Text(snd.subtitle)
                                                    .font(.system(size: 9.5))
                                                    .foregroundStyle(appearance.textMuted)
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.78)
                                            }
                                            Spacer(minLength: 0)
                                        }
                                        .padding(9)
                                        .background(active ? appearance.accentSoft : appearance.cardDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(active ? appearance.accentBorder : appearance.border, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(16)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous).stroke(appearance.border, lineWidth: 1))
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
        }
        .navigationTitle("Giao diện & Âm thanh")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPhotoPicker) {
            _U16 { img in
                appearance.saveCustomWallpaper(img)
            }
        }
    }
}

private struct _W19: View {
    @ObservedObject var engine: _E01
    @ObservedObject var appearance: _U02
    @Environment(.openURL) private var openURL
    @StateObject private var pairing = NoxAirliftPairingManager.shared
    @StateObject private var core = NoxKingCoreManager.shared
    @State private var isTesting = false
    @State private var testStatus = "Chưa kiểm tra kết nối."
    @State private var testPassed = false

    private var iosMajor: Int { AppInfo.versionTuple.major }
    private var needsAirliftPairing: Bool { iosMajor >= 27 }
    private var pairingStatusText: String {
        if pairing.hasPairingFile { return "Đã ghép đôi AirLift. Không cần làm lại." }
        if needsAirliftPairing { return "iOS (AppInfo.osVersion): CẦN ghép đôi AirLift (lấy mã PIN tại chỗ)." }
        return "iOS (AppInfo.osVersion): Không cần ghép đôi AirLift tại chỗ trên phiên bản này."
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        Image(systemName: needsAirliftPairing ? (pairing.hasPairingFile ? "checkmark.seal.fill" : "exclamationmark.triangle.fill") : "info.circle.fill")
                            .foregroundStyle(pairing.hasPairingFile ? _U01.emerald : (needsAirliftPairing ? _U01.gold : .secondary))
                        Text(pairingStatusText)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.primary)
                    }
                    Text("• iOS 27+: cần ghép đôi AirLift (bấm Bắt đầu ghép đôi để lấy mã PIN).
• iOS 26 trở xuống: không cần ghép đôi AirLift tại chỗ.
• Đã có file ghép đôi: không cần làm lại.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            } header: { Text("Tình trạng thiết bị") }

            Section("Core / Hotd0g") {
                HStack {
                    Text("Route")
                    Spacer()
                    Text(core.statusLine.isEmpty ? "Chưa kiểm tra" : core.statusLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
                Picker("Chế độ truy cập", selection: Binding(get: { core.routeMode }, set: { core.setRoute(Int32($0)) })) {
                    Text("Auto").tag(0)
                    Text("Hotd0g").tag(1)
                    Text("Chỉ WQ").tag(2)
                }
                .pickerStyle(.segmented)
                HStack(spacing: 10) {
                    Button("Kiểm tra") { core.checkHotdog() }
                        .buttonStyle(.bordered)
                    Button("Test quyền") { core.testGrant() }
                        .buttonStyle(.bordered)
                    Button("Xoá cache") { core.resetCache() }
                        .buttonStyle(.bordered)
                }
                .font(.caption.weight(.semibold))
                Text(core.lastLog)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Ghép đôi AirLift (mã PIN)") {
                Text(pairing.status)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                if pairing.phase == "pin" && !pairing.pin.isEmpty {
                    VStack(spacing: 8) {
                        Text("MÃ PIN GHÉP ĐÔI")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                        Text(pairing.pin)
                            .font(.system(size: 34, weight: .black, design: .monospaced))
                            .foregroundStyle(appearance.accent)
                        Text("Vào Cài đặt > Nhà phát triển > Remote Pairing > chọn NOX KING > nhập mã này")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Text("Đã gửi thông báo kèm mã PIN (nếu bạn rời app).")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
                HStack(spacing: 10) {
                    if pairing.phase == "starting" || pairing.phase == "requesting" || pairing.phase == "waiting" || pairing.phase == "pin" {
                        Button("Dừng") { pairing.stop() }.buttonStyle(.bordered)
                    } else {
                        Button(pairing.hasPairingFile ? "Ghép lại" : "Bắt đầu ghép đôi") { pairing.start() }
                            .buttonStyle(.borderedProminent)
                            .tint(appearance.accent)
                    }
                    Button("Xoá ghép đôi") { pairing.deletePairingFile(); core.refresh() }.buttonStyle(.bordered)
                }
                .font(.caption.weight(.semibold))
            }

            Section("Kiểm tra kết nối máy chủ") {
                HStack(spacing: 10) {
                    Circle()
                        .fill(testPassed ? _U01.emerald : Color.secondary.opacity(0.5))
                        .frame(width: 8, height: 8)
                    Text(testStatus)
                        .font(.subheadline.weight(.semibold))
                }
                Button {
                    guard !isTesting else { return }
                    isTesting = true
                    testStatus = "Đang kiểm tra kết nối..."
                    let k = engine._k0
                    Task {
                        if !k.isEmpty { await engine._ak0(k) }
                        await MainActor.run {
                            isTesting = false
                            testPassed = (engine.manifest != nil)
                            testStatus = testPassed ? "Kết nối máy chủ ổn định." : "Không thể kết nối máy chủ."
                        }
                    }
                } label: {
                    HStack(spacing: 10) {
                        if isTesting { ProgressView() } else { Image(systemName: "antenna.radiowaves.left.and.right").foregroundStyle(appearance.accent) }
                        Text(isTesting ? "Đang kiểm tra..." : "Kiểm tra kết nối")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                    }
                }
                .disabled(isTesting)
            }

            Section("Mở nhanh công cụ") {
                Button {
                    if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) }
                } label: {
                    Label("Mở Cài đặt iOS", systemImage: "gearshape")
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
        .navigationTitle("AirLift / pairing")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { pairing.refresh(); core.refresh() }
    }
}
private struct _W10: View {
    @ObservedObject var engine: _E01
    @ObservedObject var appearance: _U02
    let manifest: _V03
    @ObservedObject var appState: AppState

    private var restorePackages: [_V05] {
        manifest.patches.filter { _U01.isRestorePackage($0) }
    }

    var body: some View {
        ZStack {
            _U14(appearance: appearance)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        Text("Khôi phục & Nhật ký")
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .foregroundStyle(appearance.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                        Spacer(minLength: 6)
                        Text("An toàn")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(_U01.emerald)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(_U01.emerald.opacity(0.15), in: Capsule())
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.trailing, 48)

                    _U15(appearance: appearance) {
                        VStack(spacing: 14) {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous)
                                        .fill(appearance.accentSoft)
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "arrow.counterclockwise")
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(appearance.accent)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Khôi phục gốc 1 chạm")
                                        .font(.subheadline.weight(.black))
                                        .foregroundStyle(appearance.textPrimary)
                                    Text(engine.appliedIDs.isEmpty ? "Hệ thống đang sạch sẽ ở trạng thái gốc" : "Đang có \(engine.appliedIDs.count) tinh chỉnh hoạt động")
                                        .font(.caption)
                                        .foregroundStyle(appearance.textMuted)
                                }
                                Spacer()
                            }

                            Button {
                                Task { await engine.disableAllApplied(appState: appState) }
                            } label: {
                                Text("Khôi phục toàn bộ về mặc định")
                                    .font(.footnote.weight(.heavy))
                                    .foregroundStyle(appearance.onAccentText)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(appearance.accentGradient, in: RoundedRectangle(cornerRadius: appearance.btnRadius, style: .continuous))
                            }
                        }
                        .padding(16)
                    }

                    if !restorePackages.isEmpty {
                        Text("GÓI KHÔI PHỤC GỐC (\(restorePackages.count))")
                            .font(.caption2.weight(.heavy))
                            .tracking(1.1)
                            .foregroundStyle(appearance.textMuted)
                        VStack(spacing: 10) {
                            ForEach(restorePackages) { pkg in
                                _W07(
                                    appearance: appearance,
                                    pkg: pkg,
                                    isApplied: engine.appliedIDs.contains(pkg.id),
                                    isBusy: engine.busyID == pkg.id,
                                    showTypeBadge: false
                                ) {
                                    Task { await engine.togglePackage(pkg, appState: appState) }
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("BẢO VỆ THIẾT BỊ")
                            .font(.caption2.weight(.heavy))
                            .tracking(1.1)
                            .foregroundStyle(appearance.textMuted)
                        HStack {
                            Label("Bảo mật thiết bị", systemImage: "checkmark.shield.fill")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(appearance.textPrimary)
                            Spacer()
                            Text("Đã xác thực")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(_U01.emerald)
                        }
                        HStack {
                            Label("Kết nối máy chủ", systemImage: "lock.fill")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(appearance.textPrimary)
                            Spacer()
                            Text("Mã hoá TLS")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(appearance.accent)
                        }
                    }
                    .padding(15)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous).stroke(appearance.border, lineWidth: 1))

                    HStack {
                        Text("NHẬT KÝ PHIÊN (\(engine.sessionLogs.count))")
                            .font(.caption2.weight(.heavy))
                            .tracking(1.1)
                            .foregroundStyle(appearance.textMuted)
                        Spacer()
                        if !engine.sessionLogs.isEmpty {
                            Button("Xoá") { engine.clearLogs() }
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(appearance.textMuted)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        if engine.sessionLogs.isEmpty {
                            Text("Chưa có hoạt động nào trong phiên này.")
                                .font(.caption)
                                .foregroundStyle(appearance.textMuted)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        } else {
                            ForEach(engine.sessionLogs) { item in
                                HStack(alignment: .top, spacing: 8) {
                                    Text(item.time)
                                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(appearance.textMuted)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(appearance.subtleFill, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                                    Text(item.text)
                                        .font(.caption)
                                        .foregroundStyle(appearance.textPrimary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous).stroke(appearance.border, lineWidth: 1))
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, appearance.dock == .native ? 24 : 102)
            }
        }
    }
}

private struct _W11: View {
    @ObservedObject var appearance: _U02
    @Environment(\.openURL) private var openURL
    let guides: [_V07]
    let supportChannels: [_V06]
    @State private var expandedID: String?

    var body: some View {
        ZStack {
            _U14(appearance: appearance)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("TRUNG TÂM TRỢ GIÚP")
                            .font(.system(size: 10, weight: .heavy))
                            .tracking(1.6)
                            .foregroundStyle(appearance.accent)
                        Text("Hướng dẫn & Hỗ trợ")
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .foregroundStyle(appearance.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                        Text("Thao tác chuẩn để sử dụng mượt và an toàn")
                            .font(.caption)
                            .foregroundStyle(appearance.textMuted)
                    }
                    .padding(.trailing, 48)

                    if guides.isEmpty {
                        Text("Chưa có bài hướng dẫn nào từ Admin.")
                            .font(.caption)
                            .foregroundStyle(appearance.textMuted)
                            .frame(maxWidth: .infinity)
                            .padding(20)
                            .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    } else {
                        VStack(spacing: 10) {
                            ForEach(Array(guides.enumerated()), id: \.element.id) { gIdx, guide in
                                let isOpen = expandedID == guide.id || (expandedID == nil && guide.id == guides.first?.id)
                                VStack(alignment: .leading, spacing: 0) {
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            expandedID = isOpen ? "__none__" : guide.id
                                        }
                                    } label: {
                                        HStack(spacing: 12) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: appearance.innerRadius - 2, style: .continuous)
                                                    .fill(isOpen ? AnyShapeStyle(appearance.accentGradient) : AnyShapeStyle(appearance.accentSoft))
                                                    .frame(width: 38, height: 38)
                                                Text(String(format: "%02d", gIdx + 1))
                                                    .font(.caption.weight(.black))
                                                    .foregroundStyle(isOpen ? appearance.onAccentText : appearance.accent)
                                            }
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(guide.title)
                                                    .font(.footnote.weight(.heavy))
                                                    .foregroundStyle(appearance.textPrimary)
                                                    .multilineTextAlignment(.leading)
                                                if !guide.summary.isEmpty {
                                                    Text(guide.summary)
                                                        .font(.caption2)
                                                        .foregroundStyle(appearance.textMuted)
                                                        .lineLimit(1)
                                                }
                                            }
                                            Spacer()
                                            Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(isOpen ? appearance.accent : appearance.textMuted)
                                        }
                                        .padding(14)
                                    }
                                    .buttonStyle(.plain)

                                    if isOpen {
                                        VStack(alignment: .leading, spacing: 9) {
                                            Divider().background(appearance.border)
                                            ForEach(Array(guide.steps.enumerated()), id: \.offset) { idx, step in
                                                HStack(alignment: .top, spacing: 9) {
                                                    Text("\(idx + 1)")
                                                        .font(.system(size: 10, weight: .black))
                                                        .foregroundStyle(appearance.accent)
                                                        .frame(width: 20, height: 20)
                                                        .background(appearance.accentSoft, in: Circle())
                                                    Text(step)
                                                        .font(.caption)
                                                        .foregroundStyle(appearance.textMuted)
                                                        .fixedSize(horizontal: false, vertical: true)
                                                }
                                            }
                                            if let url = URL(string: guide.videoUrl), !guide.videoUrl.isEmpty {
                                                Button {
                                                    openURL(url)
                                                } label: {
                                                    Label("Xem video hướng dẫn", systemImage: "play.rectangle.fill")
                                                        .font(.caption.weight(.bold))
                                                        .foregroundStyle(appearance.accent)
                                                        .frame(maxWidth: .infinity)
                                                        .padding(.vertical, 9)
                                                        .background(appearance.accentSoft, in: RoundedRectangle(cornerRadius: appearance.innerRadius - 2, style: .continuous))
                                                }
                                                .padding(.top, 4)
                                            }
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.bottom, 14)
                                    }
                                }
                                .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous).stroke(isOpen ? appearance.accentBorder : appearance.border, lineWidth: 1))
                            }
                        }
                    }

                    Text("HỖ TRỢ VIP 24/7")
                        .font(.caption2.weight(.heavy))
                        .tracking(1.1)
                        .foregroundStyle(appearance.textMuted)
                        .padding(.top, 4)

                    _U17(
                        appearance: appearance,
                        primaryUrl: supportChannels.first?.url ?? _X0._d([93, 177, 254, 132, 37, 28, 66, 7, 45, 39, 168, 160, 154, 247, 174, 227, 117, 120, 66, 65, 219, 254, 79, 179, 117, 48, 221, 78, 89, 231]),
                        secondaryUrl: supportChannels.dropFirst().first?.url ?? _X0._d([18, 34, 100, 179, 113, 2, 179, 111, 158, 68, 67, 177, 246, 236, 97, 80, 225, 170, 212, 137, 123, 157, 250, 102, 40, 183, 240, 150, 71, 167])
                    )

                    if supportChannels.count > 2 {
                        VStack(spacing: 8) {
                            ForEach(supportChannels.dropFirst(2)) { ch in
                                Button {
                                    if let u = URL(string: ch.url), !ch.url.isEmpty { openURL(u) }
                                } label: {
                                    HStack(spacing: 10) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(_U01.sky.opacity(0.16))
                                                .frame(width: 34, height: 34)
                                            Image(systemName: "link")
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(_U01.sky)
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(ch.title).font(.caption.weight(.bold)).foregroundStyle(appearance.textPrimary)
                                            if !ch.subtitle.isEmpty {
                                                Text(ch.subtitle).font(.caption2).foregroundStyle(appearance.textMuted)
                                            }
                                        }
                                        Spacer()
                                        Image(systemName: "arrow.up.right").font(.caption2.weight(.bold)).foregroundStyle(appearance.textMuted)
                                    }
                                    .padding(10)
                                    .background(appearance.subtleFill, in: RoundedRectangle(cornerRadius: appearance.innerRadius - 1, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(12)
                        .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 3, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    }
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, appearance.dock == .native ? 24 : 102)
            }
        }
    }
}

private struct _W12: View {
    @ObservedObject var engine: _E01
    @ObservedObject var appearance: _U02
    let manifest: _V03
    @ObservedObject var appState: AppState
    @State private var showFullKey = false
    @State private var copiedKey = false
    @State private var _u0 = false

    private var remainingText: String {
        guard let raw = manifest.key.expiresAt,
              let date = ISO8601DateFormatter().date(from: raw) else {
            return "Vĩnh viễn"
        }
        let diff = date.timeIntervalSinceNow
        let days = diff > 0 ? Int(ceil(diff / 86400)) : 0
        return diff > 0 ? "Còn \(days) ngày" : "Đã hết hạn"
    }

    private var remainingDaysValue: String {
        guard let raw = manifest.key.expiresAt,
              let date = ISO8601DateFormatter().date(from: raw) else {
            return "∞"
        }
        let diff = date.timeIntervalSinceNow
        let days = diff > 0 ? Int(ceil(diff / 86400)) : 0
        return "\(days)d"
    }

    private var remainingProgress: Double {
        guard let raw = manifest.key.expiresAt,
              let date = ISO8601DateFormatter().date(from: raw) else {
            return 1.0
        }
        let diff = date.timeIntervalSinceNow
        if diff <= 0 { return 0.05 }
        let days = diff / 86400.0
        return min(1.0, max(0.08, days / 30.0))
    }

    private var tierBadgeText: String {
        ((manifest.key.keyTier ?? "").lowercased() == "vip" || (manifest.key.keyType ?? "vip").lowercased() == "vip") ? "KEY VIP" : "KEY THƯỜNG"
    }

    private var maskedKey: String {
        let k = manifest.key.code
        if showFullKey || k.count <= 8 { return k }
        let prefix = k.prefix(4)
        let suffix = k.suffix(4)
        return "\(prefix) •••• \(suffix)"
    }

    private let specColumns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    var body: some View {
        ZStack {
            _U14(appearance: appearance)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("TÀI KHOẢN & THIẾT BỊ")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(1.6)
                                .foregroundStyle(appearance.accent)
                            Text("Hồ sơ")
                                .font(.system(size: 26, weight: .black, design: .rounded))
                                .foregroundStyle(appearance.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        Spacer(minLength: 8)
                        HStack(spacing: 5) {
                            Circle().fill(_U01.emerald).frame(width: 7, height: 7)
                            Text("Đã xác thực")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(_U01.emerald)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(_U01.emerald.opacity(0.14), in: Capsule())
                        .overlay(Capsule().stroke(_U01.emerald.opacity(0.32), lineWidth: 1))
                        .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.trailing, 48)

                    // Executive Luxury Metallic VIP Black Card
                    _U15(appearance: appearance) {
                        VStack(spacing: 0) {
                            // Main Card Content
                            VStack(alignment: .leading, spacing: 15) {
                                // Top Row: Brand Identity + VIP Tier Badge
                                HStack(alignment: .top, spacing: 10) {
                                    HStack(spacing: 11) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous)
                                                .fill(LinearGradient(colors: [appearance.accentSoft, appearance.cardDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                                                .frame(width: 44, height: 44)
                                                .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1.2))
                                                .shadow(color: appearance.accent.opacity(0.24), radius: 10, y: 4)
                                            _U12(appearance: appearance, size: 21)
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("NOX KING")
                                                .font(.subheadline.weight(.black))
                                                .tracking(0.6)
                                                .foregroundStyle(appearance.textPrimary)
                                                .lineLimit(1)
                                            Text("EXCLUSIVE MEMBER")
                                                .font(.system(size: 9.2, weight: .heavy))
                                                .tracking(1.6)
                                                .foregroundStyle(appearance.accent)
                                                .lineLimit(1)
                                        }
                                    }

                                    Spacer(minLength: 4)

                                    VStack(alignment: .trailing, spacing: 4) {
                                        HStack(spacing: 4) {
                                            Image(systemName: "star.fill")
                                                .font(.system(size: 8.5, weight: .black))
                                            Text(tierBadgeText)
                                                .font(.system(size: 9.5, weight: .black))
                                                .tracking(0.5)
                                                .lineLimit(1)
                                        }
                                        .foregroundStyle(appearance.onAccentText)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(appearance.accentGradient, in: Capsule())
                                        .shadow(color: appearance.accent.opacity(0.35), radius: 8, y: 3)
                                        .fixedSize(horizontal: true, vertical: false)

                                        HStack(spacing: 4) {
                                            Circle()
                                                .fill(_U01.emerald)
                                                .frame(width: 5.5, height: 5.5)
                                                .shadow(color: _U01.emerald, radius: 4)
                                            Text("Active")
                                                .font(.system(size: 9.5, weight: .bold))
                                                .foregroundStyle(_U01.emerald)
                                        }
                                    }
                                }

                                // Middle Row: Etched EMV Chip + Key Serial + Remaining Days Counter
                                HStack(spacing: 11) {
                                    // Etched Metallic EMV Chip
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(LinearGradient(colors: [appearance.accent.opacity(0.38), appearance.accentSecondary.opacity(0.20), appearance.accent.opacity(0.45)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                            .frame(width: 36, height: 26)
                                            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1))
                                        Rectangle()
                                            .fill(appearance.accent.opacity(0.45))
                                            .frame(width: 36, height: 0.8)
                                        HStack(spacing: 11) {
                                            Rectangle().fill(appearance.accent.opacity(0.40)).frame(width: 0.8, height: 26)
                                            Rectangle().fill(appearance.accent.opacity(0.40)).frame(width: 0.8, height: 26)
                                        }
                                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                                            .fill(appearance.isLight ? Color.white.opacity(0.55) : Color.black.opacity(0.45))
                                            .frame(width: 11, height: 11)
                                            .overlay(RoundedRectangle(cornerRadius: 2, style: .continuous).stroke(appearance.accent.opacity(0.65), lineWidth: 0.9))
                                    }

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(maskedKey)
                                            .font(.system(size: 12, weight: .heavy, design: .monospaced))
                                            .tracking(0.8)
                                            .foregroundStyle(appearance.textPrimary)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                        Text("\(_U01.typeLabel(manifest.key.keyType, fallback: manifest.key.keyTypeLabel)) · \(manifest.key.label)")
                                            .font(.system(size: 10.5, weight: .medium))
                                            .foregroundStyle(appearance.textMuted)
                                            .lineLimit(1)
                                    }

                                    Spacer(minLength: 4)

                                    VStack(alignment: .trailing, spacing: 1) {
                                        Text(remainingDaysValue)
                                            .font(.system(size: 18, weight: .black, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(appearance.accent)
                                            .lineLimit(1)
                                        Text("CÒN LẠI")
                                            .font(.system(size: 8.5, weight: .heavy))
                                            .tracking(0.8)
                                            .foregroundStyle(appearance.textMuted)
                                    }
                                    .padding(.leading, 10)
                                    .overlay(
                                        Rectangle()
                                            .fill(appearance.border)
                                            .frame(width: 1),
                                        alignment: .leading
                                    )
                                    .fixedSize(horizontal: true, vertical: false)
                                }

                                // Slim Glowing Validity Progress
                                VStack(spacing: 6) {
                                    HStack {
                                        Text("Thời hạn bản quyền")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(appearance.textMuted)
                                        Spacer()
                                        Text(remainingText)
                                            .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(appearance.accent)
                                    }
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(appearance.cardDeep)
                                            Capsule()
                                                .fill(appearance.accentGradient)
                                                .frame(width: max(12, geo.size.width * remainingProgress))
                                        }
                                        .clipShape(Capsule())
                                    }
                                    .frame(height: 6)
                                }
                            }
                            .padding(16)

                            // Frosted Edge-to-Edge Security Footer Band
                            HStack(spacing: 8) {
                                HStack(spacing: 5) {
                                    Image(systemName: "checkmark.shield.fill")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(_U01.emerald)
                                    Text("Khoá cố định 1 thiết bị")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundStyle(_U01.emerald)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.82)
                                }
                                Spacer(minLength: 4)
                                HStack(spacing: 6) {
                                    Text("TLS · AES-256")
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(appearance.textMuted)
                                        .lineLimit(1)
                                    Text("v\(_E01.ipaVersion)")
                                        .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                                        .foregroundStyle(appearance.accent)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(appearance.accentSoft, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                                }
                                .fixedSize(horizontal: true, vertical: false)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(appearance.isLight ? Color(red: 0.059, green: 0.090, blue: 0.165).opacity(0.045) : Color.black.opacity(0.34))
                            .overlay(Rectangle().fill(appearance.border).frame(height: 0.8), alignment: .top)
                        }
                        .background(
                            ZStack {
                                LinearGradient(
                                    colors: appearance.isLight
                                        ? [Color.white, Color(red: 0.945, green: 0.961, blue: 0.988), Color(red: 0.910, green: 0.937, blue: 0.980)]
                                        : [Color(red: 0.094, green: 0.110, blue: 0.165), Color(red: 0.047, green: 0.055, blue: 0.086), Color(red: 0.031, green: 0.039, blue: 0.063)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                RadialGradient(
                                    colors: [appearance.accent.opacity(appearance.isLight ? 0.18 : 0.24), Color.clear],
                                    center: .topTrailing,
                                    startRadius: 6,
                                    endRadius: 170
                                )
                                RadialGradient(
                                    colors: [appearance.accentSecondary.opacity(appearance.isLight ? 0.10 : 0.16), Color.clear],
                                    center: .bottomLeading,
                                    startRadius: 6,
                                    endRadius: 150
                                )
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 108, weight: .bold))
                                    .foregroundStyle(appearance.accent.opacity(0.06))
                                    .rotationEffect(.degrees(-12))
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                                    .offset(x: 16, y: 12)
                            }
                        )
                        .clipShape(RoundedRectangle(cornerRadius: appearance.cardRadius, style: .continuous))
                    }

                    // Key & UID Vault Card
                    VStack(alignment: .leading, spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("MÃ KEY KÍCH HOẠT")
                                    .font(.system(size: 10, weight: .heavy))
                                    .tracking(1.1)
                                    .foregroundStyle(appearance.textMuted)
                                Spacer()
                                Text("Đang hoạt động")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(appearance.accent)
                            }
                            HStack(spacing: 6) {
                                Text(maskedKey)
                                    .font(.system(.footnote, design: .monospaced).weight(.bold))
                                    .foregroundStyle(appearance.textPrimary)
                                    .lineLimit(1)
                                Spacer()
                                Button { showFullKey.toggle() } label: {
                                    Image(systemName: showFullKey ? "eye.slash" : "eye")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(appearance.textPrimary)
                                        .frame(width: 28, height: 28)
                                        .background(appearance.subtleFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                }
                                Button {
                                    UIPasteboard.general.string = manifest.key.code
                                    copiedKey = true
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copiedKey = false }
                                } label: {
                                    Image(systemName: copiedKey ? "checkmark" : "doc.on.doc")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(copiedKey ? _U01.emerald : appearance.accent)
                                        .frame(width: 28, height: 28)
                                        .background(appearance.accentSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.border, lineWidth: 0.8))
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("MÃ THIẾT BỊ (UID)")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(1.1)
                                .foregroundStyle(appearance.textMuted)
                            HStack {
                                Text(engine._h0)
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(appearance.textMuted)
                                    .lineLimit(1)
                                Spacer()
                                Button(_u0 ? "Đã chép" : "Chép") {
                                    UIPasteboard.general.string = engine._h0
                                    _u0 = true
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { _u0 = false }
                                }
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(_u0 ? _U01.emerald : appearance.accent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(appearance.subtleFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .fixedSize(horizontal: true, vertical: false)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.border, lineWidth: 0.8))
                        }
                    }
                    .padding(15)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous).stroke(appearance.border, lineWidth: 1))

                    // 6-Tile Device Telemetry Card
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("Thông tin thiết bị", systemImage: "iphone")
                                .font(.footnote.weight(.heavy))
                                .foregroundStyle(appearance.textPrimary)
                            Spacer()
                            Text("Thời gian thực")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(appearance.textMuted)
                        }

                        LazyVGrid(columns: specColumns, spacing: 8) {
                            deviceTile(icon: "iphone", label: "DÒNG MÁY", value: _U03.modelName)
                            deviceTile(icon: "gearshape.fill", label: "HỆ ĐIỀU HÀNH", value: _U03.iosVersion)
                            deviceTile(icon: "cpu", label: "RAM / CPU", value: _U03.ramAndCpu)
                            deviceTile(icon: "internaldrive.fill", label: "BỘ NHỚ TRỐNG", value: _U03.storageSummary)
                            deviceTile(icon: "battery.100", label: "PIN THIẾT BỊ", value: _U03.batterySummary, valueColor: _U01.emerald)
                            deviceTile(icon: "sparkles", label: "PHIÊN BẢN APP", value: "v\(_E01.ipaVersion)", valueColor: appearance.accent)
                        }
                    }
                    .padding(15)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous).stroke(appearance.border, lineWidth: 1))

                    Button {
                        engine._lk0()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                            Text("Đăng xuất Key khỏi thiết bị")
                        }
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(_U01.danger)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(_U01.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: appearance.btnRadius, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: appearance.btnRadius, style: .continuous).stroke(_U01.danger.opacity(0.34), lineWidth: 1))
                    }

                    Text("NOX KING Exclusive v\(_E01.ipaVersion) · © Bui Thai Hien")
                        .font(.caption2)
                        .foregroundStyle(appearance.textMuted.opacity(0.7))
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 4)
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, appearance.dock == .native ? 24 : 102)
            }
        }
    }

    private func deviceTile(icon: String, label: String, value: String, valueColor: Color? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(appearance.accent)
                Text(label)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(appearance.textMuted)
            }
            Text(value)
                .font(.caption.weight(.heavy))
                .foregroundStyle(valueColor ?? appearance.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: appearance.innerRadius - 1, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius - 1, style: .continuous).stroke(appearance.border, lineWidth: 0.8))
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