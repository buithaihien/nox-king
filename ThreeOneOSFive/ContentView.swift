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
    static let _k: UInt32 = 1795024502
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
    private static let _r: Set<String> = Set(_X0._db("wnp3hwghvfzC7BKHe0BKTZsQWMEdVCuuGMW/uMWqPaVZ3BaAb/Whxpg5sceoGnM6LkQtlOBVtGrFZrihvKY9d/k490ktPERLlaIMLWWvy567TJ5fuMm9/vKu9qwO1m/GgDOOyOi6NNkbaGgaZ6TQ2YVxm1ZhbcAJFVTkxFH//Iy8Ix6NlRPifObEw8uC6QfM2oPx1WJwwIgUB+W4lA/yugF8F+75dMDpsvTwamYJsiD58FR104boyGYobfrhSF1m5dJzJ2zbQYgfA5rloYDvXFhAIbm0YqFFphdJonakIvxIaj7645HByqiChKnoMFeVe+BlmjRDe4wkGJQIvLLiIsxgqKhvS2yhGh7hRiT49PT2KO0ceM8eHiMmPwK62Oqd2wSQYrjIE+oJaqIgsITdOKQTi+htEj1SQGXKsTQL+Eq7BOeyfZFpoKtlUTsNwNAgvFHvtjFnqn7PNReDJDaiKfC/9BaZs+Z+2iAbGWg+FRFgQWsDYPn8HEWIKjbP6thjLpupsixRMTpjkfxjzaOOhVbwnPCb8sE1RRjZlIZccy0gn5h5xspRI+FO5lbR85tRs1Mtw8Fx8+366UJS2realxJoFBBHalAotBCso1xq03VAQfzLHS7x46H8Gi8h2KIgnPBktVFRM7pQ6+MXhUJSYGtiZtF7zVPMcEwLzPTpEzNjmNZRZZQccCbFmnfPKs8vfCWPQFVq7IdsEqrLX8O7GoaXLJDj7/g7kcGH4jVYwEzm2NVvwzxq3D7wrzAAJc91reUQpPco37+Z3xPYvWo+7qUbV1vTbmCYne26tGL6CxF3EM9ql7RQHNb/ebsraTvlv6Sm2k5VoxSDz219ec4Srt0IpgN7eOJR1qifWMk60Rzy106JjwgjdScMB/NmWtUb2VffqiNutEL1ciZnXjvmy+tB3UKcoae64fywCSKNXDkBL3FOMforYrZ5ap5iPjQK5rIMgOxtG+t9fGEBP2RgfZA1f+j7BfyADrtMRkvbclxRwEOs86pLRx2yIVpjNN0pVWRyorbQv0jH60/k93QWn60EXlAfOewpPCIsY59+TsOtVYUQi79WfBEN49uxHH3PpwYp/Ir4hsEd8Nz75DF7H50EzQZEz9EwQ9UHwpIiscQ9IjHx3Tfj7/4BeTqDfFoRFP61YWfexIqvhUtGbY/rJXZEoAWmFg0Y3JzrLMXgJoeYQ/HU466DmoDecXTCPcnJiEW9c3sLDRCkgMxcVpJa2/5lFeb7CEteqigNCJKiKYNFDfUpbnSh7Lr9yHjR21mtw/66MR6yNnDO7GQM+A61ED5o+cdVNd6t9nWGDbD4B2FBg59DhbtpNKh2CyxJJ75i4bIvel/btKM1VkfNHqOtjdE7hYrcgELEdMOCfobSvr3skh4LPHoIkfjoEV1203UtGfIJwb/55WL13QqJAUgeTvAPI2WclqTdQS9wtMs6S170ec0eJu2aJjNLHOARkyJB+mZ5MEGUnYgqPVmswuu5C8LWCW8GUiaz6j0qUgeqay5mfQKGxMSxvHUKxuVaH9jx2mPTEo+OY2qyuztbFI40STnMFQgnDEM2iGBtQzWWjQFCZaT4RoYPrLeWFqmalCM1q3K3oe/KNGBtRKSXAV7fnkKUl8tDEnGE4vlzPxJKzbSFbzREEQPgPpcGWcJzhT9dIAbXWHLnnzCtlkK8PMc8Xc37IqJ6y8NSNvm7OBwmKzjClNsfpDrUBnjZf1JinWCDeYbpyw6CLNQEX+eTKO0EdyG57IJ7T9jqtJ8gwL8gLF7TuUOscGv09OyjBkhGpWmQeqx+vc5ees9PQR4tKJs9TqWX89YHLBZaFZFcOfrFUaRdfAG9hO5hkhc6iOOAeApG52+lE8zkHU6RTeOfDSnmtv+GaVRv1d14mYccGCBdGFbcxDo3pHIDflQj9F2eli3Epts/8F1HJF3DYGx+3gu7YuHyBGFo8nT3x0wiPnJJg9N1Cwe9LelHj/q6tj1zkwHfUOlQGe3wxq0/YlEFyH0n9Ez+UqwJcT1M+xSToAP3BRN/AyNq7i2OSxdOLZDM6RpBZcCWUEVXLkQZXm8pjBHaHr/XRgyrdDL1ShzWtbGzP7EW9epcRUMGh21M57DV4UtQ/CLa/u/8tgw350tFcRFU9uBSkrGJaI4gxFcqDRojonlUlWP0OPSvEEDUrZET7Jw90R+l9QSym0DN6Xf1hmJIHxoDdFbLAGEXgzy4xPIBd5KHYPYgit/CNr0KGsE+5leMBNsbQ9PBQnATq1aSU26PVkhV2tAmuosrG2QLngV74zpyGhgqQm1QG8EgtBxrLq+vznqkowY41pcsoqzPEjEFR2/kufcLUd5mRiv419XSIxU2UjThDJL8iRfD/YRENSVVg90i9m41CZ6V6HJjQCayPtoKNoHS9UUeEN/EQGKLzzp3T0+erYNEfEwNoxdn7m3OY9+MBrL2TJIXVau1xs1f94TpUHQEEYFOzTZT++jx1PXeVgR/3PN3W+LvRRJmpP1B2UZNfwNFyuYZmzD6Tu3tYhz9TIv++suwUpoT7VLul4ECbcSyu6puyr6uqcyMeZ75UFN+3gRLctFPs6nX5S5NZlVmfFu6ILbWjvWjmCR/8Iop3BTCkCbpw18p12eC+EaxR61cBu4y1W5qY1FrQCIywgygi8ccZkD3wjOzbyHwBKzFEgqclhrPbjrV2oWnLsz3nUlJLfLxz3gfCog3tXnLX8HewPKz8ALtyRdyoPwEB4D9rW3CthLbvUAcxyB8zO/NeG5KJu2MIC+iasHIHrNKtcTQ7kpNKPC0vOBueTeLQ5hWci5pVep4HG5WkelkQJfiTcBynMpXvjX+muMLhNCwcfqptp82yx2SNwUJ0ie+YtOrC/EWIWgvAsd83DR1AJRarzM4oGl4cV/ukqprBVPuxM+yqcWgNilJW5tc26t9djkwzVc2bhO62ADBII4w5D7CaBLR6QaFKVwUqkg3WbG3PUZfSvWiJ3PoswCb1Sfozj5tMrEq5s3DZ3wHRg5BZCmiukbStGhXcK+eOkzhJNkcyEAQGocKtt3ty0SHcBcfizvjOQwsAqQ5EQqpm0eSA7dc55SbAyg+KxsEtGxZkVRoZoc3eyqbjdZfjQIWev+PQQ0vtc7MComkRSVBuAxseNJk8vM1XG93oxOVwRYdlb+UY204KGLinSOAxMZyvdZRHxEL9guvmTUmtQiENY1m+elAzI0DrRH2XJCn1KuPAuHDGBh/D6wNsOR5p4R5TJjoVDuO8Uc7bG2mXhmRj5UFqRDsBaucrEEIYThZ0ZoUp0Hf7gja9YRsVxgR4qgj89s0Y+eUhOIy6tXkoN/SKGjcOdg1pGHnTG3oEPkE+J0u0OEBs8TisUFhL2j2bWc/3byWPuk1zlXNWhjbK7JxR9v+MapfOImBZn0Gm4Y4SCxO5caHpTykAAXQtyJ3qTOm0LkkY9REyzxWiTPYt+YIiapIH9NOaZcBqJUAFVl3+pnxwedLUAB2bEZILabke2jAq3hxOGTrfHdO6bQLFzjUxl6OoEPIoRRfGS1rCL+ulo87shPUrZKKKF7GsivifGswiT82vpJwMA8Vw/KFlC77uBgK7m3z8Cetl9HCEo//vkkLcB7kGCFsmswpE8KQXa2lWCtK8X04buvTVOP7DuR6PokXBaWeIol9H9BYUyBGaGJXvkxMIzvTrnb35mmiE6MNMWXGbjQljh9C7dACsQ8D5rE1x+q4ZqMBOwjgMpVJC3lKMbjP7I73r99Zy1nG2ExL69N+g+Td1IocQ+iwn+yVgzuSwCR9W/U3yOqr6cN8yM/P0L/8HCEenY4guK3pAJsEK83PQIaWrwwVIEheImGjmuDuaqivCCDRVYJqo1p7wbbFa9yqc4GyqMK8xQQFIQwXe3QnAK6/2GTgB41bvzZ1UrJclDB3cCDvGuW2JfWMO9KvRQkh+T807cuBci5ac4vDWiSt5Zwtg4RolT3s8flYySm1Sl7A7KuCK9d5mt8erVeYS49RkJ1yzsfKSHSRnz6V6FCrI7NDB3xCy835nelh6qEbokaAWrfZq8/sTBh/UE4xdodUM9DSFEbblBCgzOBqIt/S7lk9KEzM9N3CH33ZTYdNatI9vHOimnsFrHqAU7zqFNCFX2wjCQQfG7ZwqCJgLcSgosZ3rJHCMpHDkEi655MUmk289jTtRwYI+nFDOzH6TIKOzZ7Mk1UvgFMRV1GyL0swKcxQnnVyKt1NZlOtoFnOxSOF8p3bEtsYTcmmqHjysTiBhoLWnapfJ40Zf3gHiRz6OLuEaKBM/ay/dy99CF+4t7zkI5Vxr/RxwX9UYxDk6cydpX3CyTh9YEN6rBGJW/cGgb8xJSOUc7M0iOTvKQr7r81MZEq+HGFMzUQijjN0N5X0O9vlrNzfLMdm89x9aKmnsE9oqV6lhpfzx3qNICvJfHq2UvSe04r6B7ptPTSb6t84hHL6ev5W442qdYv+yfml0W29snPidQfskbHNNotwM4xDLqjbX08pUQU8aUzd0996mGHV5JLDkwJrSbDRXRhUCMV45o18J3eUYSRtpvE9fnVgAsFAKsXcGpEN8dAyA6vaVpxsE496gNo6TqKCYhIdRhcHnalqt/LsVkZMa0O2Q4YgvEmCj+cOGLRiNBNWqfKhinYAYiZiK3kvmM0lQWED/EwrkesEj2zcCPnz1xOJYju5aq93ExBSfFxJzgeN1Z4SNeLBwdFj9m1JTzl1zkPnA8Te2+Asvw7OM5yhOZItG0vOvcrQfM9lGyB/pQ405lNW9NBJ0IOjQylK+6KLLHqqqyIE1xZfZligGfs/n2G73TsxpIpq2/xotWDyM59ZPo3woT7z7JQCVTJMOXBXxgI8e+rfiLxHVMoH+hmeUG6OLCWvAmIR25n2u89raH0K0s6Z+Fo8HO35R8E7GkGaVKKzEbA5HX3AfkAlskjWpeP6ubKVbRbiP6/QvhW4YhZRrSbXIXkaLuMm+QlJ9Aw0E5sgAEJ2VTkh0jU/EcGhyBGr8i/UK9UBIZzcKtPoYwustFqUHMX4w/S4aJE2qsZ5H0tJ612awLYLh37zTi0HV3MjfYe6hkS7NBiFA1Eh5BECEjH7E0TN3NcAcPXe0CvaxQA7U073TIeglcAZlhbR57M/LsXl1KaNfZ5wSnMRDMQ59DKTzvhT5oysWKl9zab1xg84GdC0Pt0DIJYAU5+ZMvRrSHS8ocPgZy3KhlWm").split(separator: ",").map(String.init))
    private static let _b: [String] = _X0._db("15+dF5+QwIoOW+4EbwFEFogZuU/ExVg4hAaCrq6S09xV+E4QMq/VneEhUoLNhU7ThEQn67alE9GSe4raKaYWtT7pYz1V3v2n1GhQVtjIgvbH8hJ0qFLFGKZh7slNBp+gdNWn/9Ctfa/htAWU0LGYypgdthMJ+7P478tVQVyt3u7h50v7cHoAHwq539u8I4MSnpAZt7aa/Sov9qYJ7M3jSRC89C/x5sYOczbCjVfCXfNzPLHtDDNn99zWltokF+f5zFonL8jmtfJG").split(separator: ",").map(String.init)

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

struct _V04: Codable {
    let serverName: String
    let appVersion: String
    let mode1Label: String
    let mode2Label: String
    let categories: [String]
    let supportChannels: [_V06]
    let guides: [_V07]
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

struct _V02: Codable {
    let deviceId: String
    let whitelisted: Bool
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
    private static let service = _X0._d([4, 149, 166, 45, 215, 170, 214, 26, 72, 35, 245, 222, 233, 206, 157, 255, 91, 123, 48, 202, 210, 248, 219, 245, 194, 142, 156, 25])
    private static let keyAccount = _X0._d([173, 81, 130, 140, 234, 6, 167, 48, 60, 138, 233, 81, 252, 89, 217, 25, 26, 253, 88, 160, 47, 85])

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
        if let legacy = UserDefaults.standard.string(forKey: "noxking.key"), !legacy.isEmpty {
            saveKey(legacy)
            return legacy
        }
        return ""
    }

    private static let uidAccount = _X0._d([86, 219, 62, 229, 196, 179, 202, 38, 181, 198, 161, 89, 187, 183, 204, 229, 73, 248, 187, 15, 78])
    private static let devSkAccount = _X0._d([205, 3, 206, 214, 31, 190, 6, 142, 121, 34, 33, 152, 98, 227, 133, 83, 90, 41, 124, 96, 104, 13, 16, 209, 100])
    private static var cachedUID: String?
    private static var cachedDevSK: Curve25519.Signing.PrivateKey?

    static func loadOrCreateDeviceUID() -> String {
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

    static func deviceSigningKey() -> Curve25519.Signing.PrivateKey {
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

    static func signDeviceRequest(_ req: inout URLRequest, path: String, nonce: String, ts: String, uid: String) {
        let sk = deviceSigningKey()
        let pkHex = sk.publicKey.rawRepresentation.map { String(format: "%02x", $0) }.joined()
        let msg = _X0._d([22, 238, 128, 56, 233, 77, 222, 197, 67, 19, 44, 98, 63, 176, 101]) + [nonce, ts, uid, path].joined(separator: "|")
        if let sig = try? sk.signature(for: Data(msg.utf8)) {
            let sigHex = sig.map { String(format: "%02x", $0) }.joined()
            req.setValue(pkHex, forHTTPHeaderField: _X0._d([118, 244, 94, 103, 228, 104, 58, 107, 165, 205, 251, 18, 223, 171, 99, 208]))
            req.setValue(sigHex, forHTTPHeaderField: _X0._d([158, 21, 92, 28, 15, 118, 151, 166, 224, 88, 116, 87, 27, 0, 197, 245, 95]))
        }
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

enum _S01 {
    private static var applied = false

    static func _c1() {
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
            _X0._d([137, 101, 182, 109, 41, 2, 188, 252, 190]),
            _X0._d([9, 13, 164, 234, 69, 95, 179, 88, 98, 171, 21, 23, 143, 23, 132, 11, 4]),
            _X0._d([110, 81, 158, 1, 173, 39, 255, 83, 82, 57, 187]),
            _X0._d([167, 175, 70, 165, 136, 2, 76, 171, 15, 91, 2]),
            _X0._d([35, 25, 243, 17, 227, 7, 240, 30, 155, 212, 228]),
            _X0._d([158, 230, 199, 16, 24, 164, 215, 205, 124, 204, 167, 48, 39, 26, 194, 194]),
            _X0._d([219, 43, 72, 156, 244, 142, 69, 187, 106, 198, 202, 190]),
            _X0._d([85, 64, 122, 53, 194, 38, 226, 123, 68, 80, 223]),
            _X0._d([170, 73, 73, 163, 137, 96, 90, 113, 51, 159, 114, 187, 176, 225, 54, 18, 149]),
            _X0._d([58, 102, 118, 31, 67, 67, 104, 73, 27, 14, 89, 10, 54]),
            _X0._d([241, 194, 91, 43, 131, 133, 101, 31, 195, 231, 241, 176, 45, 38, 47]),
            _X0._d([123, 201, 188, 64, 11, 252, 157, 143, 93, 99, 163, 69, 98, 174, 219, 146, 38]),
            _X0._d([249, 91, 116, 84, 32, 225, 163, 237, 233, 107, 50]),
            _X0._d([232, 200, 14, 121, 45, 161, 70, 15, 19, 95, 36, 103, 180, 175, 157, 106, 164, 216, 72]),
            _X0._d([177, 57, 61, 69, 161, 3, 146, 26, 33, 131, 69, 115, 46, 88, 244, 10, 184, 122, 22]),
            _X0._d([139, 100, 122, 10, 151, 96, 209, 179, 145, 39, 113, 110, 99, 113, 121]),
            _X0._d([202, 217, 123, 98, 164, 3, 148, 198, 1, 60, 121, 53, 48]),
            _X0._d([1, 237, 90, 64, 63, 17, 146, 192, 24, 108, 234]),
            _X0._d([218, 99, 190, 123, 239, 134, 122, 42, 113, 129, 139, 232, 24, 114])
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
        if let httpEn = cfDict["HTTPEnable"] as? Int, httpEn == 1,
           let host = cfDict["HTTPProxy"] as? String, !host.isEmpty { return true }
        if let httpsEn = cfDict["HTTPSEnable"] as? Int, httpsEn == 1,
           let host = cfDict["HTTPSProxy"] as? String, !host.isEmpty { return true }
        if let socksEn = cfDict["SOCKSEnable"] as? Int, socksEn == 1,
           let host = cfDict["SOCKSProxy"] as? String, !host.isEmpty { return true }
        if let pacEn = cfDict["ProxyAutoConfigEnable"] as? Int, pacEn == 1 { return true }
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
            _X0._d([201, 229, 240, 44, 207, 204, 51, 36, 211, 181, 149, 197, 215, 170, 32, 254, 154, 13, 230, 240, 188, 201, 103, 139, 179, 132, 238]),
            _X0._d([4, 96, 8, 146, 137, 131, 119, 14, 147, 194, 226, 89, 208, 167, 96, 223, 150, 67, 47, 250, 68, 71, 32, 62, 60, 101, 22, 217, 144, 70, 144, 120, 167, 206]),
            _X0._d([13, 39, 23, 55, 70, 73, 159, 11, 149, 136, 96, 153, 38, 49, 179, 79, 165, 234, 47, 163, 217, 163, 7, 154, 251, 126, 89]),
            _X0._d([197, 208, 151, 69, 132, 58, 90, 0, 83, 137, 239, 41, 89, 207, 43, 43, 248, 196, 68, 140, 38, 100, 102, 108, 165, 49, 136]),
            _X0._d([43, 68, 181, 229, 196, 250, 35, 169, 190, 44, 252]),
            _X0._d([95, 219, 199, 17, 151, 125, 32, 57, 179, 153, 5, 171, 190, 183, 64, 228, 93, 143, 45, 253, 209, 110, 60, 146, 17, 127])
        ]
        for bp in badPaths where !bp.isEmpty {
            if fm.fileExists(atPath: bp) {
                return "Phát hiện thiết bị Jailbreak hoặc công cụ đọc tệp không được phép (chặn tuyệt đối trên mọi thiết bị)."
            }
        }
        let hardTokens: [String] = _X0._db("3Vtu16388TP98VU7VbSbW5Wky3ZPo9ONVdgT0SYodqoBeguSfWKSUZuYmoR6cTRrTDhBBlggt548Su9LWPLT9NVALbzM4LQy+PgcN280i1y92466kSZlf+e1N4BmUZRvAEVyuzlCj28EmQknYcv6nBrq6SJPY9uLVMhnOzwcuOOVVjah5nHww7R0DvurfV+7flgJRApQpSU40PnpPOhSLStWwFEetDyvHxgv4ZJQ8naIRxcE9N2738RuNzElNCkwB4zIbc3EMjX8p7nQoqKFiewj7QPUaSVpJxuXeHnJ4O2K56VDh1vXjosI2Ji44MO3I1kKKXZ3tRrzmMHml9IVbqaZu9CVrTkDCxbrMwsBztX3EXWUI+H8Iabi3K/a0rX3RzDlep9Ojwg7daSLwP2mzoQ4MoEwpR+wXwxhj0RHobL5sp7E7HHc1pMT1qHBlhVcL/LjziEpc54cWrCKE+jRl2usUVQYdWBdIWd9GqW1heMrJX89hhd+SCE=").split(separator: ",").map(String.init)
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
        let vpnTokens: [String] = _X0._db("dqfyMRWXYIH9cpGyuWV+eIGP3/hQVY6oWE3QQd3tpkcrqb9K+hlJe4YPl5iyr7AS").split(separator: ",").map(String.init)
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
        if let dyld = env[_X0._d([194, 80, 64, 241, 91, 129, 136, 15, 75, 131, 70, 63, 67, 159, 233, 72, 87, 122, 254, 53, 175, 192, 211, 40, 18])], !dyld.isEmpty {
            return true
        }
        for (k, _) in env {
            let lk = k.lowercased()
            if lk.contains(_X0._d([68, 159, 208, 135, 213, 74, 152, 178, 133, 240, 134, 21, 75, 98, 118, 78, 202])) || lk == _X0._d([229, 172, 205, 232, 246, 35, 226, 162, 113, 25, 60, 16, 37, 193, 23, 196]) {
                return true
            }
        }
        let bPath = Bundle.main.bundlePath.lowercased()
        if bPath.contains(_X0._d([157, 121, 162, 143, 12, 245, 11, 248, 160, 212, 249, 167, 169, 99, 194, 113, 161])) {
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

private enum _D01 {
    private static let magic = Data("NOXKINGPATCH\0".utf8)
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
                let aad = Data("NOXKINGPATCH/v\(v)/key/\(env.packageID.uuidString)".utf8)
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
            let aad = Data("NOXKINGPATCH/v\(v)/payload/\(env.packageID.uuidString)".utf8)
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
            throw NSError(domain: "NoxKing", code: 500, userInfo: [NSLocalizedDescriptionKey: "Lỗi giải mã gói NOX KING."])
        }
        return out
    }
}

enum _B01 {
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

    static func emergencyRestoreAll() {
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
    private static let _encHost: [UInt8] = [233, 66, 220, 36, 114, 59, 39, 56, 58, 66, 211, 59, 216, 44, 219, 163, 47, 78, 23, 132, 254, 236, 45, 129, 89, 224, 221, 53, 246, 233, 19]
    private static let _encSig: [UInt8] = [112, 206, 24, 97, 227, 244, 191, 193, 153, 47, 157, 34, 44, 111, 210, 22, 33, 169, 193, 39, 7, 199, 192, 8, 52, 243, 4, 132, 185, 35, 151, 12, 226, 45, 137, 81, 252, 6, 168, 218, 40, 133, 204, 67, 129, 126, 1, 178, 76, 165, 11, 75, 105, 114, 61, 124, 9, 245, 190, 160, 174, 222, 109, 41, 15, 72, 31, 163]

    private static func decodeHost() -> String { _X0._d(_encHost) }
    private static func decodeSigKey() -> String { _X0._d(_encSig) }
    private let secureSession: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.connectionProxyDictionary = [:]
        cfg.urlCache = nil
        cfg.httpShouldSetCookies = false
        cfg.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        cfg.timeoutIntervalForRequest = 25
        return URLSession(configuration: cfg, delegate: _P01(), delegateQueue: nil)
    }()
    @Published var securityBlockedReason: String?
    @Published var isDeviceWhitelisted = false
    static let ipaVersion = "2.8"
    @Published var isCheckingWhitelist = false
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
        self.licenseKey = _K01.loadKey()
        if let hard = _S01._cHard() {
            self.securityBlockedReason = hard
            _B01.emergencyRestoreAll()
            Task { @MainActor [weak self] in
                await self?.reportSecurityAlert(hard, hard: true)
            }
        } else if let soft = _S01._cSoft() {
            self.securityBlockedReason = soft
            Task { @MainActor [weak self] in
                await self?.verifyWhitelistWithServer()
                guard let self else { return }
                if !self.isDeviceWhitelisted {
                    _B01.emergencyRestoreAll()
                    await self.reportSecurityAlert(soft, hard: false)
                } else if !self.licenseKey.isEmpty {
                    let saved = self.licenseKey
                    await self.activateKey(saved)
                }
            }
        } else if !self.licenseKey.isEmpty {
            let saved = self.licenseKey
            Task { @MainActor [weak self] in
                await self?.activateKey(saved)
            }
        }
    }

    func effectiveThreatReason() -> String? {
        if let hard = _S01._cHard() { return hard }
        if isDeviceWhitelisted { return nil }
        return _S01._cSoft()
    }

    func verifyWhitelistWithServer() async {
        guard let url = URL(string: serverBaseURL + _X0._d([234, 152, 45, 183, 243, 31, 100, 101, 200, 144, 253, 94, 18, 242, 24, 77, 3, 150, 212, 21, 3, 125, 43, 96, 167, 109, 225, 118, 220, 214, 169])) else { return }
        isCheckingWhitelist = true
        defer { isCheckingWhitelist = false }
        do {
            let reqNonce = makeNonce()
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 12
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.setValue(reqNonce, forHTTPHeaderField: _X0._d([242, 86, 156, 244, 186, 191, 222, 101, 188, 158, 101, 237, 10, 103, 147]))
            req.setValue(String(Int(Date().timeIntervalSince1970)), forHTTPHeaderField: _X0._d([181, 211, 68, 23, 90, 122, 16, 26, 75, 235, 146, 234]))
            req.setValue(Self.ipaVersion, forHTTPHeaderField: _X0._d([20, 209, 63, 142, 175, 171, 251, 222, 122, 60, 73, 128, 103, 23, 231, 131, 23, 67, 48, 81, 127]))
            req.httpBody = try JSONEncoder().encode(["deviceId": hardwareDeviceID])
            let (data, response) = try await secureSession.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return }
            let decoded = try JSONDecoder().decode(_V02.self, from: data)
            let pubHex = Self.decodeSigKey().trimmingCharacters(in: .whitespacesAndNewlines)
            let pubData = Data(hexString: pubHex)
            guard pubData.count == 32,
                  let pubKey = try? Curve25519.Signing.PublicKey(rawRepresentation: pubData),
                  let ts = decoded.secTs,
                  let rNonce = decoded.secNonce,
                  !reqNonce.isEmpty,
                  rNonce == reqNonce,
                  abs(Int(Date().timeIntervalSince1970) - ts) <= 300,
                  let sigHex = decoded.secSig,
                  sigHex.count == 128 else {
                return
            }
            let sigData = Data(hexString: sigHex)
            guard sigData.count == 64 else { return }
            let msg = [_X0._d([133, 9, 24, 201, 62, 0, 250, 76, 154, 43, 107, 164, 194]), rNonce, String(ts), decoded.deviceId, decoded.whitelisted ? "1" : "0"].joined(separator: "|")
            guard pubKey.isValidSignature(sigData, for: Data(msg.utf8)) else { return }
            if decoded.whitelisted {
                self.isDeviceWhitelisted = true
                self.securityBlockedReason = _S01._cHard()
            } else {
                self.isDeviceWhitelisted = false
                self.securityBlockedReason = _S01._c6()
            }
        } catch {
        }
    }

    func recheckSecurity() {
        _S01._c7()
        if let hard = _S01._cHard() {
            self.securityBlockedReason = hard
            self.manifest = nil
            self.appliedIDs = []
            _B01.emergencyRestoreAll()
            Task { @MainActor [weak self] in
                await self?.reportSecurityAlert(hard, hard: true)
            }
            return
        }
        if isDeviceWhitelisted {
            self.securityBlockedReason = nil
            return
        }
        let soft = _S01._cSoft()
        self.securityBlockedReason = soft
        if let soft {
            Task { @MainActor [weak self] in
                await self?.verifyWhitelistWithServer()
                guard let self else { return }
                if !self.isDeviceWhitelisted {
                    self.manifest = nil
                    self.appliedIDs = []
                    _B01.emergencyRestoreAll()
                    await self.reportSecurityAlert(soft, hard: false)
                }
            }
        }
    }

    private func reportSecurityAlert(_ reason: String, hard: Bool = false) async {
        let alertPath = _X0._d([38, 141, 213, 167, 14, 161, 202, 83, 198, 212, 5, 43, 144, 71, 165, 22, 243, 108, 215, 86, 17, 142, 76, 143, 93, 117, 217, 108, 244, 104])
        guard let url = URL(string: serverBaseURL + alertPath) else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 8
        let reqNonce = makeNonce()
        let tsStr = String(Int(Date().timeIntervalSince1970))
        let uid = hardwareDeviceID
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(reqNonce, forHTTPHeaderField: _X0._d([225, 49, 164, 68, 120, 198, 46, 212, 223, 252, 22, 250, 55, 170, 146]))
        req.setValue(tsStr, forHTTPHeaderField: _X0._d([110, 249, 62, 156, 38, 61, 123, 111, 141, 142, 141, 216]))
        req.setValue(Self.ipaVersion, forHTTPHeaderField: _X0._d([121, 226, 47, 224, 11, 59, 94, 227, 244, 43, 118, 238, 205, 117, 171, 162, 45, 60, 43, 96, 95]))
        _K01.signDeviceRequest(&req, path: alertPath, nonce: reqNonce, ts: tsStr, uid: uid)
        let payload: [String: Any] = [
            "code": self.licenseKey,
            "deviceId": uid,
            "reason": reason,
            "hard": hard
        ]
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        _ = try? await secureSession.data(for: req)
    }

    private func makeNonce() -> String {
        UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
    }

    private func verifyServerSignature(_ decoded: _V03, expectedNonce: String) -> Bool {
        let pubHex = Self.decodeSigKey().trimmingCharacters(in: .whitespacesAndNewlines)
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
            _X0._d([43, 197, 160, 19, 202, 24, 153, 52, 170, 231]),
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

    var serverBaseURL: String { Self.decodeHost() }
    @Published var licenseKey: String = ""
    @Published var manifest: _V03?
    @Published var appliedIDs: Set<String> = []
    @Published var busyID: String?
    @Published var isLoading = false
    @Published var statusText: String = ""

    func updateServerURL(_ raw: String) {}

    var hardwareDeviceID: String {
        _K01.loadOrCreateDeviceUID()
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
        let actPath = _X0._d([173, 81, 93, 150, 89, 26, 58, 17, 14, 113, 208, 188, 45, 117, 57, 209, 172, 165, 129, 26, 90, 200, 238, 221])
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
            let uid = hardwareDeviceID
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.setValue(reqNonce, forHTTPHeaderField: _X0._d([124, 1, 63, 39, 236, 203, 124, 213, 108, 103, 37, 250, 208, 40, 200]))
            req.setValue(tsStr, forHTTPHeaderField: _X0._d([83, 32, 1, 131, 120, 245, 243, 26, 218, 65, 88, 247]))
            req.setValue(Self.ipaVersion, forHTTPHeaderField: _X0._d([167, 206, 120, 234, 242, 67, 17, 43, 0, 28, 162, 139, 84, 177, 124, 254, 66, 111, 89, 14, 35]))
            _K01.signDeviceRequest(&req, path: actPath, nonce: reqNonce, ts: tsStr, uid: uid)
            let body: [String: String] = [
                "key": trimmed,
                "deviceName": AppInfo.hardwareDisplayName,
                "deviceSystem": "iOS \(AppInfo.osVersion)",
                "deviceId": uid,
                "ipaVersion": Self.ipaVersion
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
                    if (msgObj["banned"] as? Bool) == true {
                        securityBlockedReason = msg
                    }
                } else {
                    statusText = "Key không hợp lệ, đã hết hạn hoặc đang khoá ở máy khác (HTTP \(statusCode))."
                }
                return
            }

            let decoded = try JSONDecoder().decode(_V03.self, from: data)
            guard verifyServerSignature(decoded, expectedNonce: reqNonce) else {
                statusText = "Xác thực chữ ký máy chủ thất bại — từ chối phiên không hợp lệ."
                return
            }
            self.licenseKey = decoded.key.code
            self.manifest = decoded
            self.appliedIDs = Set(decoded.key.appliedPatchIds)
            _K01.saveKey(decoded.key.code)
            appendLog("Kích hoạt NOX KING · \(decoded.patches.count) chức năng", kind: "ok")
        } catch {
            statusText = "Không thể kết nối máy chủ. Vui lòng kiểm tra mạng và thử lại."
        }
    }

    func logoutKey() {
        _K01.deleteKey()
        UserDefaults.standard.removeObject(forKey: "noxking.key")
        licenseKey = ""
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
                try await _B01.applyPackage(packageID: pkg.id, data: fetched.data, password: effectivePassword)
                appliedIDs.insert(pkg.id)
                statusIsError = false
                showTopToast(kind: .enabled, title: "Đã bật thành công", message: pkg.name, autoDismiss: 3.0)
                appendLog("Bật \(pkg.name) (\(pkg.targetAppName))", kind: "ok")
            } else {
                let cached = try? await fetchAndDecryptPackageWithRefresh(pkg, manifest: &currentManifest)
                let effectivePassword = (password?.isEmpty == false) ? password : cached?.packagePassword
                try await _B01.restorePackage(packageID: pkg.id, data: cached?.data, password: effectivePassword)
                appliedIDs.remove(pkg.id)
                statusIsError = false
                showTopToast(kind: .disabled, title: "Đã tắt & khôi phục gốc", message: pkg.name, autoDismiss: 3.0)
                appendLog("Tắt & khôi phục \(pkg.name)", kind: "warn")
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
        _ pkg: _V05,
        manifest: inout _V03
    ) async throws -> (data: Data, packagePassword: String?) {
        do {
            return try await fetchAndDecryptPackage(pkg, manifest: manifest)
        } catch {
            let nsErr = error as NSError
            let shouldRefresh = nsErr.code == 401 || nsErr.code == 403 || (error is CryptoKitError)
            if shouldRefresh {
                await activateKey(manifest.key.code)
                if let refreshed = self.manifest {
                    manifest = refreshed
                    return try await fetchAndDecryptPackage(pkg, manifest: refreshed)
                }
            }
            throw error
        }
    }

    private func fetchAndDecryptPackage(
        _ pkg: _V05,
        manifest: _V03
    ) async throws -> (data: Data, packagePassword: String?) {
        if let threat = effectiveThreatReason() {
            throw NSError(domain: "NoxKing", code: 403, userInfo: [NSLocalizedDescriptionKey: threat])
        }
        if let token = manifest.clientToken,
           let hexKey = manifest.vaultKey {
            let reqNonce = String((UUID().uuidString + UUID().uuidString).replacingOccurrences(of: "-", with: "").prefix(32)).lowercased()
            let baseVaultStr = serverBaseURL + _X0._d([204, 89, 211, 101, 24, 185, 133, 114, 84, 126, 194, 89, 188, 227, 154, 219, 29, 27, 11, 100, 251, 230]) + pkg.id + "?eph=2&rn=" + reqNonce
            guard let vaultURL = URL(string: baseVaultStr) ?? pkg.encryptedUrl.flatMap(URL.init(string:)) else {
                throw NSError(domain: "NoxKing", code: 400, userInfo: [NSLocalizedDescriptionKey: "Không thể tải gói dữ liệu."])
            }
            var req = URLRequest(url: vaultURL)
            req.timeoutInterval = 30
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.setValue(reqNonce, forHTTPHeaderField: _X0._d([227, 73, 188, 115, 206, 18, 129, 116, 139, 106, 148, 104, 81, 134, 72]))
            req.setValue("2", forHTTPHeaderField: _X0._d([155, 104, 246, 63, 186, 237, 41, 189, 152, 201, 73, 159, 10]))
            let (encData, response) = try await secureSession.data(for: req)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if !(200...299).contains(code) {
                let serverMsg = (try? JSONSerialization.jsonObject(with: encData) as? [String: Any])?["error"] as? String
                throw NSError(domain: "NoxKing", code: code, userInfo: [
                    NSLocalizedDescriptionKey: serverMsg ?? "Máy chủ từ chối tải dữ liệu (HTTP \(code))"
                ])
            }
            let payload = try JSONDecoder().decode(_V01.self, from: encData)

            guard let ivData = Data(base64Encoded: payload.iv),
                  let cipherData = Data(base64Encoded: payload.ciphertext),
                  let tagData = Data(base64Encoded: payload.tag) else {
                throw NSError(domain: "NoxKing", code: 422, userInfo: [NSLocalizedDescriptionKey: "Gói mã hoá bị hỏng."])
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
                let devId = manifest.key.deviceId ?? hardwareDeviceID
                let kdfMsg = _X0._d([185, 67, 1, 141, 47, 119, 26, 85, 99, 218, 190, 13, 133, 8, 6]) + "\(manifest.key.code):\(devId):\(pkg.id):\(reqNonce):\(ephHex)"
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

    private func syncPackageToggle(manifest: _V03, patchId: String, applied: Bool) async throws {
        guard let url = URL(string: serverBaseURL + _X0._d([190, 161, 24, 37, 212, 145, 237, 60, 151, 56, 126, 9, 70, 50, 58, 59, 198, 67, 35, 57, 178, 115, 248, 243, 46, 183, 3, 160, 161, 167])) else { return }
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
    var primaryUrl: String = "https://zalo.me/0986946241"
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
                    let target = primaryUrl.isEmpty ? "https://zalo.me/0986946241" : primaryUrl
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
                    let target = secondaryUrl.isEmpty ? "https://zalo.me/0986946241" : secondaryUrl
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
                        let finalStr = target.isEmpty ? "https://zalo.me/0986946241" : target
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
    let deviceUID: String
    let isChecking: Bool
    let onRetry: () -> Void
    @State private var copiedUID = false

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

                    Text(deviceUID)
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
                        UIPasteboard.general.string = deviceUID
                        copiedUID = true
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { copiedUID = false }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: copiedUID ? "checkmark.circle.fill" : "doc.on.doc")
                            Text(copiedUID ? "Đã sao chép UID" : "Sao chép UID gửi Admin")
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(copiedUID ? _U01.emerald : appearance.accent)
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
                        if let u = URL(string: "https://zalo.me/0986946241") { openURL(u) }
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
            if let threat = engine.securityBlockedReason {
                _W03(
                    appearance: appearance,
                    reason: threat,
                    deviceUID: engine.hardwareDeviceID,
                    isChecking: engine.isCheckingWhitelist
                ) {
                    engine.recheckSecurity()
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
                            latestVersion: manifest.config.latestIpaVersion ?? "2.8",
                            message: manifest.config.updateMessage ?? "",
                            updateUrl: manifest.config.updateUrl ?? "",
                            forceUpdate: manifest.config.forceUpdate == true
                        ) {
                            dismissedUpdateVersion = manifest.config.latestIpaVersion ?? ""
                        }
                        .zIndex(950)
                    }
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
                engine.recheckSecurity()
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
    @State private var copiedUID = false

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
                                Task { await engine.activateKey(inputKey) }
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
                            Text(engine.hardwareDeviceID)
                                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(appearance.textPrimary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Button(copiedUID ? "Đã chép" : "Sao chép") {
                            UIPasteboard.general.string = engine.hardwareDeviceID
                            copiedUID = true
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copiedUID = false }
                        }
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(copiedUID ? _U01.emerald : appearance.accent)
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
                            if let u = URL(string: "https://zalo.me/0986946241") { openURL(u) }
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
            if inputKey.isEmpty && !engine.licenseKey.isEmpty {
                inputKey = engine.licenseKey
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
                            Task { await engine.activateKey(engine.licenseKey) }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(appearance.accent)
                                .frame(width: 38, height: 38)
                                .background(appearance.card, in: Circle())
                                .overlay(Circle().stroke(appearance.border, lineWidth: 1))
                        }
                    }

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
                                let target = manifest.config.supportChannels.first?.url ?? "https://zalo.me/0986946241"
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

    @State private var searchText = ""
    @State private var selectedFileType = "all"
    @State private var statusFilter = "all"
    @State private var passwordInput = ""

    private let gridColumns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
    private let chipGridColumns = [GridItem(.flexible(), spacing: 5), GridItem(.flexible(), spacing: 5), GridItem(.flexible(), spacing: 5)]

    // Exclude "Khôi phục gốc" packages so they ONLY appear in the Recovery tab (_W10)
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

    private var filtered: [_V05] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return nonRestorePatches.filter { pkg in
            if selectedFileType != "all" && (pkg.fileType ?? "vip").lowercased() != selectedFileType {
                return false
            }
            let isOn = engine.appliedIDs.contains(pkg.id)
            if statusFilter == "on" && !isOn { return false }
            if statusFilter == "off" && isOn { return false }
            if !q.isEmpty {
                let hay = "\(pkg.name) \(pkg.targetAppName) \(pkg.category) \(pkg.fileTypeLabel ?? "")".lowercased()
                if !hay.contains(q) { return false }
            }
            return true
        }
    }

    var body: some View {
        ZStack {
            _U14(appearance: appearance)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 11) {
                    HStack(spacing: 6) {
                        Text("Chức năng")
                            .font(.system(size: 22, weight: .black, design: .rounded))
                            .foregroundStyle(appearance.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                        Spacer(minLength: 4)
                        // Grid / List Toggle
                        HStack(spacing: 2) {
                            Button {
                                withAnimation(.easeInOut(duration: 0.18)) { appearance.featureGridMode = true }
                            } label: {
                                Image(systemName: "square.grid.2x2.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(appearance.featureGridMode ? appearance.accent : appearance.textMuted)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 6)
                                    .background(appearance.featureGridMode ? appearance.accentSoft : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(.plain)

                            Button {
                                withAnimation(.easeInOut(duration: 0.18)) { appearance.featureGridMode = false }
                            } label: {
                                Image(systemName: "list.bullet")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(!appearance.featureGridMode ? appearance.accent : appearance.textMuted)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 6)
                                    .background(!appearance.featureGridMode ? appearance.accentSoft : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(2)
                        .background(appearance.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(appearance.border, lineWidth: 1))
                        .fixedSize(horizontal: true, vertical: false)

                        HStack(spacing: 2) {
                            statusPill("all", "Tất cả")
                            statusPill("on", "Bật")
                            statusPill("off", "Tắt")
                        }
                        .padding(3)
                        .background(appearance.card, in: Capsule())
                        .overlay(Capsule().stroke(appearance.border, lineWidth: 1))
                        .fixedSize(horizontal: true, vertical: false)
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(appearance.accent)
                        TextField("Tìm tên chức năng, ứng dụng đích...", text: $searchText)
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
                    .padding(.vertical, 10)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.border, lineWidth: 1))

                    // Edge-to-edge aligned Category Filter Bar (Zero clipping on every screen size)
                    if availableTypes.count <= 5 {
                        HStack(spacing: 4) {
                            ForEach(availableTypes, id: \.0) { item in
                                categoryChipButton(item)
                            }
                        }
                        .padding(4)
                        .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.innerRadius + 2, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius + 2, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    } else {
                        LazyVGrid(columns: chipGridColumns, spacing: 5) {
                            ForEach(availableTypes, id: \.0) { item in
                                categoryChipButton(item)
                            }
                        }
                        .padding(5)
                        .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.innerRadius + 2, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius + 2, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    }

                    if filtered.isEmpty {
                        VStack(spacing: 6) {
                            Text("Không tìm thấy chức năng phù hợp")
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(appearance.textPrimary)
                            Text("Thử đổi từ khoá hoặc bộ lọc phía trên.")
                                .font(.caption2)
                                .foregroundStyle(appearance.textMuted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    } else if appearance.featureGridMode {
                        LazyVGrid(columns: gridColumns, spacing: 10) {
                            ForEach(filtered) { pkg in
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
                            ForEach(filtered) { pkg in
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
                .padding(.top, 12)
                .padding(.bottom, appearance.dock == .native ? 24 : 102)
            }
        }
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

    private func categoryChipButton(_ item: (String, String)) -> some View {
        let active = selectedFileType == item.0
        return Button {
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

    private func statusPill(_ id: String, _ title: String) -> some View {
        let active = statusFilter == id
        return Button(title) { statusFilter = id }
            .font(.system(size: 10.5, weight: .bold))
            .foregroundStyle(active ? appearance.onAccentText : appearance.textMuted)
            .lineLimit(1)
            .padding(.horizontal, 7.5)
            .padding(.vertical, 5)
            .background(active ? AnyShapeStyle(appearance.accentGradient) : AnyShapeStyle(Color.clear), in: Capsule())
            .buttonStyle(.plain)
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
                    HStack {
                        Text("Khôi phục & Nhật ký")
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .foregroundStyle(appearance.textPrimary)
                        Spacer()
                        Text("An toàn")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(_U01.emerald)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(_U01.emerald.opacity(0.15), in: Capsule())
                    }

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
                            Label("Anti-Tamper & UID", systemImage: "checkmark.shield.fill")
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
                        Text("Thao tác chuẩn để sử dụng mượt và an toàn")
                            .font(.caption)
                            .foregroundStyle(appearance.textMuted)
                    }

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
                        primaryUrl: supportChannels.first?.url ?? "https://zalo.me/0986946241",
                        secondaryUrl: supportChannels.dropFirst().first?.url ?? "https://zalo.me/0986946241"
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
    @State private var copiedUID = false
    @State private var showPhotoPicker = false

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
                        }
                        Spacer()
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
                                Text(engine.hardwareDeviceID)
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(appearance.textMuted)
                                    .lineLimit(1)
                                Spacer()
                                Button(copiedUID ? "Đã chép" : "Chép") {
                                    UIPasteboard.general.string = engine.hardwareDeviceID
                                    copiedUID = true
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copiedUID = false }
                                }
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(copiedUID ? _U01.emerald : appearance.accent)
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

                    // Supported iOS Versions Card (iOS 17 / 18 / 26 / 27 Beta)
                    VStack(alignment: .leading, spacing: 11) {
                        HStack(spacing: 8) {
                            ZStack {
                                RoundedRectangle(cornerRadius: appearance.innerRadius - 4, style: .continuous)
                                    .fill(appearance.accentSoft)
                                    .frame(width: 28, height: 28)
                                Image(systemName: "checkmark.shield.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(appearance.accent)
                            }
                            Text("Phiên bản iOS hỗ trợ")
                                .font(.footnote.weight(.heavy))
                                .foregroundStyle(appearance.textPrimary)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text("iOS 17 – 27")
                                .font(.system(size: 9.5, weight: .heavy))
                                .foregroundStyle(_U01.emerald)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(_U01.emerald.opacity(0.14), in: Capsule())
                                .fixedSize(horizontal: true, vertical: false)
                        }

                        // Major Releases Box (matches demo 1:1)
                        VStack(spacing: 0) {
                            iosMajorRow(title: "iOS 17", range: "17.0 – 17.7", majorPrefix: "17.")
                            Rectangle().fill(appearance.border).frame(height: 0.7)
                            iosMajorRow(title: "iOS 18", range: "18.0 – 18.7.1", majorPrefix: "18.")
                            Rectangle().fill(appearance.border).frame(height: 0.7)
                            iosMajorRow(title: "iOS 26", range: "26.0 – 26.6.1", majorPrefix: "26.")
                        }
                        .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.border, lineWidth: 0.8))
                        .clipShape(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))

                        // iOS 27 Beta Section (matches demo 1:1)
                        VStack(alignment: .leading, spacing: 8) {
                            iosBetaHeader()
                            VStack(spacing: 0) {
                                iosBetaRow(title: "Developer Beta 1", build: "24A5355q")
                                Rectangle().fill(appearance.border).frame(height: 0.7)
                                iosBetaRow(title: "Developer Beta 2", build: "24A5370h")
                                Rectangle().fill(appearance.border).frame(height: 0.7)
                                iosBetaRow(title: "Dev Beta 3 / Public Beta 1", build: "24A5380h")
                                Rectangle().fill(appearance.border).frame(height: 0.7)
                                iosBetaRow(title: "Dev Beta 4 / Public Beta 2", build: "Beta")
                            }
                            .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous).stroke(appearance.border, lineWidth: 0.8))
                            .clipShape(RoundedRectangle(cornerRadius: appearance.innerRadius, style: .continuous))
                        }
                    }
                    .padding(15)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: appearance.cardRadius - 2, style: .continuous).stroke(appearance.border, lineWidth: 1))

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

                    Button {
                        engine.logoutKey()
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
        .sheet(isPresented: $showPhotoPicker) {
            _U16 { img in
                appearance.saveCustomWallpaper(img)
            }
        }
    }

    private func iosMajorRow(title: String, range: String, majorPrefix: String) -> some View {
        let current = UIDevice.current.systemVersion.hasPrefix(majorPrefix)
        return HStack(spacing: 8) {
            Circle()
                .fill(_U01.emerald)
                .frame(width: 6, height: 6)
            Text(title)
                .font(.caption.weight(.heavy))
                .foregroundStyle(appearance.textPrimary)
                .lineLimit(1)
            Text(range)
                .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                .foregroundStyle(appearance.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 6)
            Text(current ? "Đang dùng" : "Hỗ trợ")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(current ? _U01.emerald : appearance.textMuted)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background((current ? _U01.emerald : appearance.textMuted).opacity(0.14), in: Capsule())
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 13)
        .frame(height: 44)
    }

    private func iosBetaHeader() -> some View {
        let is27 = UIDevice.current.systemVersion.hasPrefix("27.")
        return HStack(spacing: 6) {
            Text("iOS 27 BETA")
                .font(.system(size: 10, weight: .heavy))
                .tracking(1.0)
                .foregroundStyle(appearance.textMuted)
                .lineLimit(1)
            Spacer(minLength: 6)
            Text(is27 ? "Đang dùng · 4 bản Build" : "4 bản Build")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(_U01.emerald)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 2)
        .padding(.top, 4)
    }

    private func iosBetaRow(title: String, build: String) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(appearance.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Spacer(minLength: 8)
            Text(build)
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .foregroundStyle(_U01.emerald)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(_U01.emerald.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 13)
        .frame(height: 42)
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