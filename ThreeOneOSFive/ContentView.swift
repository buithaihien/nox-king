import CFNetwork
import CommonCrypto
import CryptoKit
import Darwin
import MachO
import Security
import SwiftUI
import UIKit

private enum _X0 {
    static let _m: [UInt8] = [201, 57, 33, 205, 66, 176, 62, 71, 164, 58, 43, 219, 214, 120, 130, 66]
    static func _d(_ enc: [UInt8]) -> String {
        let bytes = enc.enumerated().map { $0.element ^ _m[$0.offset % _m.count] }
        return String(bytes: bytes, encoding: .utf8) ?? ""
    }
    static func _db(_ b64: String) -> String {
        guard let raw = Data(base64Encoded: b64) else { return "" }
        let bytes = raw.enumerated().map { $0.element ^ _m[$0.offset % _m.count] }
        return String(bytes: bytes, encoding: .utf8) ?? ""
    }
}

private final class _P01: NSObject, URLSessionDelegate, @unchecked Sendable {
    private static let _r: Set<String> = Set(_X0._db("+QgZqHODWHeTDRnu5UrhJPEJGK8mgVx2kwgT6u5OtXDlCRT4cNUIIZwJTb+wTrcn8V9A9HSHDiKSDB2/sEq6I/0VEfshgAYjk15KvbJAtXTwDhCoIIEPdZBcTu3hHrp2/lwN/XqBCXfAC0q65U62d/oAEfwjglh+kQMZ7+MdsXb+XUPhcokGIpQCSuLnHOAgrw4W+XWIXH6SWUi+tEC7IPgNEP5ugQp0kVwZ6eMbtyb7DBOpddEMdp0OE7i1S+En/wtAqCGcD3CdCRLp4RmydPgNFPl7hwZ+xV5IvuQeuiT6DUf6JIASdpMDTbm1SbZ6qApFqXKAWCOWDk6650u2d/FaQvlx0lhrlQJIvuAb5Cf+W0f8dtUId8YITujiT+B6rV9E9XSIXSWICxLo50y2JP0KEKhy1lojxg0f6+FJtSb9XUT0cIZfcpMWGrm3TeBwqFgZrnSFCneVWxPp706yc/gBR/Vy0lskkFwH6eQZsCH4XxavJtVacJQOSLjnHbVy+FsUq3aABiSXCxv35EywIP8AFvlw1l0llV8eueQZ4CTwARn0etIHc5ENGer6Srdx+VpC9SeJBnSWCx7r5BrjJvAPR/QggVglxQtJ6+9UsCGoW0SsJNUNcMAKHbi3SrAjq1gW/nuBXXeUCRi/5E2ucKpcEK4ggFwhnV4Zve8ds3L7ABj+JNJbdZUPGu7kG7Fu+1wV+XOADCbGDxO4tEC3dvgAFfhz0wYilQNP4rcb5HHlC0T6INYPccdZGeniQLcj/ltDqHDRX3+SAx3s40i1dPgVEv0mgAZ+kVsSuuJMuiP7DxP9e4EIdJEPGemySeR3+wkN/nLWXCXFCEjo5EqxeqwLQPR6hQpwxVwS7O9Lsyf8DBHhcYFfI5IMH+OwQLNy/QgS9SGHDX/CCRK+t0yxcPkIEv5ugwp2k1hJ6+Ab4XT5CRapI4FcfpILSOLkSOB6qFsVriecDXOdXk264ki3eqoMRP90gw91l1gY4u4Z53XwDBT6cdMSdJBeE7rhS+cn+wkZqXvSXSPGCk/i4063cPkAEvkghFtrlw8Tv7BLuyb+DxWsJIlbdsYNHe2zQeF7/gtFq3GFDCKICRzqt0iyJqoJFP5x0g1wlgtK7LMd4Hb5XBn5c4lbcJQWGLjjHrpzr1xA+CTRXH+WWR3vtB7jcKxYRK4j1l0jwQIH6LBOsSCrCxn8dtJbdpMOTrjuGrR2+gBCq3KIWnHADx335R67e6paFfp20V0hx18fv7Ad5nfxDhj5dIYLIpANE7/6TLIk/1hH/XGECCadA0q65xvmc60MFPgjhFt+x1lO7eRUtnarDBX4I9EGJpYPTu3jGbVxqlgQ+CbTDHDCWRjtskqudvwIFf0ggwxzk19J4rUbuiH8WxWrctQJJZEJG+LnHrVu/Q9EqSGDCH+dCh/tsk2xI/0MEqsggw93kFtJ4+Yc4SPlDRioddEKc5ZbSL3mHeN0+wEW/XeADnKQWB7p4062IP8VFa9ygAcklQoY7+JBtiTwWEP4dNJcJpdYSuqyTrB1+ggN+STRDXaWDE/jskvjc/hdEK52iAtyxQ5N4+ZP4SCoXRfhdtZYc5IKT+7iGrsh8Q9FrCDWXCTCWR7s50rncv0JEaluhQ90xghIvrUaunP5XRWuJtULI8ACHujvSeMmr1oXrnCcC3XCCk7qtUznd/FcQvtwiQx+lVgd6+VJtST5DhX7dYEScpEITey0HOEk+FgWrCSJW3HHXx3s5Eizda8NR/xw0VxrkQ8f6uNL4HP6XROuJIlaI8YNHui0HuAn+FgVqHLRW3eIDx7i5E6yev1cQvR0g19xkFgS7bNK4yCsCRCuJ4BcJpwWHu3uHLR7+QxA/yGIBnCUAkrvtEuycPwIGP0n1F0hwV4H7uFM5iT/ABL8J4IJf5QJEu3gT+B1+wlAqybTD3GUCk3340+6I68NRagmgAZyl1wfvuNBu3qtWxWsJ9FYfsdYTrr6TbUmrAkU9XHVWCOWWBnts0ixdPhdQPR71F9+wFwf7eJUt3v+Dxj9codYcJICHr/mHuEm/AkZ+nDWByGdD0/u4U2ud6gLR65yg1h3xwIYueZBsiCrX0D5coYOc8YKEuPuTLZu/FoU9XaGBiORD03u7h22e/5cFvlxiQZ1wAhJ7uZIs3LlDEKucdQJf8EOTuqyTed2/AwV+iOACiKSAhzos062JPAVFKl3hgp+nVhO77JK53LxW0KrIdFad5xbGL7lQLVw+l0N+3eHXSHBCE264UvkI6gKGfl0ggtwlVwY6OQZsHH/CkDhdIkJdZ1YE77nTeN6/1xHrnOHCSaRDUq9tE+zdfhdR65uhl8llltJ7OMet3OqWxWrdtYOdpEMGevlHuAk/18X+XScCCWXCBPr7k20cPwKEPUj0Qt3wAsc6LVBuibxW0WscokSccYDSOvuHbp0rFsRq3WGCSTCW0/t4xvme/FbF/9zhAdrklkd6rIZ4XGoC0WoJIANdpEKHbmzSLF0rQtA+yTVCneIDRy57krhJvEPFfkhhA13kVwcurUbtyGrCBT7IIQLcZMWHLm0TrZ1qA8TrCfVXyScAkm95E21I6gME/8mgA8hwl8H7LJItyerWxf1cIMNfsICSOLiTbMnrAkY+SfVXCHBXEr34R2xdapbGa920wpwlAMbuLcasXT8DBCvI4ZYc5FeSeP6QLMj8AkZ9SfRC37CWBjt4hu3dvFYF6t6hQtynQoS4rRUunf/CUf0c9MNcZYOT7q0Gbt3/glD+CTVX3fAWE7o4B6uevwPF/sjhQh1wV8bubNN4SfwCxSuc9QGf50KSu2wT7Ru8QFEq3qBWiKWChm+tEizev0ME6h2g1h/kg4c6eMb5yPlARmrdoMGI8dcE72wHLMkqAFH+XCJD3aRXE2+4x66cKgVGax1gVoikg8e4uVLtCT9CxeucIZbcpcCE+uySLIm8QEN9SOICHHCXhq55E+0IPwORPh1iFt+lgtI7eNAsHqoC0PhetUGdZYLSemzT+Z2+QkW9XGGX3aSDRm95hzhIfsAGK5uiFskwF8d4+5M5HGtARavc4EMcsZbGOq3G7EkqlsQ/iacBiHFXBy/5B2wIasNFv170lx/wQpJ6OVOtHSrXxb4I4USf8JfH720SOMk8ApA+SaAWnGTXknrtB3gIPsKRP510wlrnQtO6bBNtXrxXRT1c4BbJcUNSbrjQLVx/l1E/HeEBiaIAx25tR3hcv8LF/l7hwghlw0f7eZPtXuoWkf/etMLJpMWErrnSbZy+wwQ9HXTCyXGAx6/70zndPpdFPgh1Ap0kwMH4rdO5yH5CBOoc9EJI8UDT7mzS7Zz8A1F+XWIXyOTWRv37xnncf8LEv8jhQ9/nVxNv7IasXf6XUepcIYLdZRZG+r6QeAnqAgQrnuHCCHBChrv4U62IfhbRPh00QghnQsfueNU43L9CRj/e9EOdcdfHui0TOMhrw1H/yTWXXGdAhq4s0yuI/gKEvQmgw11nAtK67RNtCf8DBapcdQNdcYLSL7hHrtuqwkZ+CaHDiWdDB+950GzI/4KRPkj1g4jkQ5KvuEZsiflWxOrI9ULdMELH7i1HLUjqwAT/HCACHOTChq6s0q1e6oVQ/l3iAshlghO77cbtXf/WBWoeoYPdcULGO3nG7cm8F0Nr3aJD3OVDxvpskiydP8KRfp2gFh1wQ1OuOVMsiH8CxnhIIYJccIITr+yGed6/g4UriaDCCTGCk3t5Rvmc60NF/1u0ltzxg8duLRNsnf/WhH8cYZfcpYMT73iTLZ3+QFFrCOcXCLGChu55Ui6cfBbGK8hgwwklwhO7+JMtXv5DBj4coYSJcJeE+OwHbNz+QhC+XPRW3TBAhvqtB66IKwMF/53gFtrxlxNve4e5nL9DRL+dogJI5JbE7q3TrIh+FgT9HWGCSaIWRvr4U7ge6xfEfhxgVgllVsd7uActHWqDUSvJ4kJJMAWSOjkHuQm8F8V+ySJDXHACx245U61cfAAEfR3iQp0kFgHuOFMsyT+CUf5IIJff8ACE7mwSud1+FoQ+XOCDCLCDxj3tUGyJPsPR/0k0g8lkAoa47RKsHD7DhT8e9ILJMUISe76G+BxqlpDr3WGDnSVXx6+5kmxeq8BRalxiV91l1wSv7NU4SCrDBP/JodccMILGey3HLQj+QgQ/nqGCyXAXBq4skyuIatbGK52hFp/kFgT6+JL53P5DBGoI4MPJpIDTe7nTLturQgSqSCBDH6QWR/usxrhdK9aGfshhlwlwgwSvbdKuyDlXRX+I9YHJZcPH+zlT7d3qgAX9XbWXXeSXhy/7hvgdfkVRfl61A0jlglOvrIat3KoDRT0J4ULdp0NHevnG7B1/g4NqXuECXOXCEq5sh21IP5fQPRy1l11wQxJ7u9JsnOrCBPhJokLI5RfE76yGbV7/AsUrySJXCLGCxq550zmcPgJEalu1Q4jlwgZ7bcd4HP4DxKucNUKf8JcErmzS+B3+VsVrnScW3WXXh+65ku0Jv5bFv0niVhynQ9J6uJKsHL+AEX/IIkSIpcPT+nuTLN7rF0R/3KCCyTCWx3i5ku6Ia0PE/57hgxrwQ8SurcZunP/CRH0IYIMJcJcHrnkTeAjrQoWqSSDDnGIXxzvsBrmI/wMQ6l3hgokkA0YuuVO4Hb9CECsdYkHJJwWTuzhQORyrwkY+CTVBnOXDRnitRyzI/kJGf9zhwcikQkHvuFBsSHwWxH/JNQGJsULGL7kSeFx+AsT9SPTXSWUAhr3sxrhd/wOEa5wiQ52nFkfv+BP4HOoWBD/ddJfIZUITez6HeYk/lxDryHRDHDFCEro7kzmcfEOQ/omhA52lFkd7eBU5yeqDBX0dNIHf5xZTuLuTrB3qwAS+XKJDCLBWRni5kCuJ6xaGPR10w4klwpN6edO5HWsCkP1IIMOcMAISbqzTLBurF9C+3fTXyPGWB7itxzgdKxfRPV21F91lgka6rRLt3TlXxH8d9NbdMdZGejvGuQnrwkX+SDVByGVXhm44km1J/gVR/56iQghnAJNvuEbsiPxARP6dIZfcMJbHbqySrV28F8NqyCIWCLHDR7i5067IPAIEfsggVtylQsd7+IbtHPxWhThJNQJdMBbT+jnG7R2/V9H/CCEDSXBXBu4tRzmI/APFvxu1ltwkgMd7uFLunf8Dhb+J4MJJp0PTuy3HLYm8FpC9HQ=").split(separator: ",").map(String.init))
    private static let _b: [String] = _X0._db("uUtOtTvdXymIWUO6pBTnMeVJTr82w0kuw11Oqfoa9zC5FUykNt1ONctCUvewEeYmpVxT4TDVTybGVk73pQzwJ6hUDbkq30xrzE5fq7UZ9iGhXFPhKsRKN4RZSrW3CvtuukxTqiecTzLFVF+uuw3uNuVKSawm30k1y1lAvqJU7i2mVw2+NtFNL4hNQqmzC+oju1INvizZWCGIXk64pAHyNuVQT7knwl0i1E4Ht7kb4y7pWkDhMsJRP90aSLr6HOcgvF4BriM=").split(separator: ",").map(String.init)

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
    let iv: String
    let tag: String
    let ciphertext: String
    let ephMode: Int?
    let ephSalt: String?
}

enum _K01 {
    private static let service = _X0._d([170, 86, 76, 227, 44, 223, 70, 44, 205, 84, 76, 245, 165, 29, 225, 55, 187, 92, 15, 187, 35, 197, 82, 51])
    private static let keyAccount = _X0._d([168, 90, 85, 164, 52, 213, 97, 43, 205, 89, 78, 181, 165, 29, 221, 41, 172, 64])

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
            _X0._d([170, 250, 149, 163, 37, 144, 93, 166, 31, 159, 11, 171, 190, 187, 32, 44, 233, 77, 226, 96, 33, 216]),
            _X0._d([186, 74, 77, 166, 43, 220, 82, 52, 211, 83, 95, 184, 190]),
            _X0._d([170, 64, 66, 191, 43, 192, 74]),
            _X0._d([175, 85, 68, 181, 43, 222, 89]),
            _X0._d([165, 80, 67, 171, 46, 213, 70]),
            _X0._d([187, 92, 87, 168, 35, 220, 77, 34, 214, 76, 78, 169]),
            _X0._d([160, 94, 64, 160, 39, 215, 81, 35]),
            _X0._d([186, 88, 85, 168, 46, 220, 95]),
            _X0._d([165, 86, 66, 172, 46, 217, 95, 55, 215, 78, 68, 169, 179]),
            _X0._d([171, 95, 69, 168, 33, 194, 71, 55, 208]),
            _X0._d([175, 86, 84, 161, 38, 213, 93, 53, 221, 74, 95]),
            _X0._d([173, 76, 76, 189, 38, 213, 93, 53, 221, 74, 95, 190, 178]),
            _X0._d([170, 64, 79, 167, 39, 211, 74]),
            _X0._d([164, 86, 67, 164, 46, 213, 77, 50, 198, 73, 95, 169, 183, 12, 231]),
            _X0._d([186, 76, 67, 190, 54, 194, 95, 51, 193, 86, 68, 186, 178, 29, 240]),
            _X0._d([189, 78, 68, 172, 41, 217, 80, 45, 193, 89, 95]),
            _X0._d([165, 80, 67, 165, 45, 223, 85, 34, 214]),
            _X0._d([172, 85, 77, 168, 41, 217, 74]),
            _X0._d([186, 76, 67, 190, 54, 217, 74, 50, 208, 95])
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

    static func _c6() -> String? {
        if _c2() {
            return "Phát hiện trình gỡ lỗi (Debugger) đang gắn vào ứng dụng."
        }
        if _c3() {
            return "Phát hiện công cụ can thiệp / Hook / Crack trong bộ nhớ."
        }
        if _c5() {
            return "Phát hiện dịch vụ phân tích bộ nhớ bất thường."
        }
        if _c4() {
            return "Phát hiện Proxy / công cụ bắt gói tin mạng đang bật. Vui lòng tắt Proxy rồi thử lại."
        }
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
    private static let _encHost: [UInt8] = [161, 77, 85, 189, 49, 138, 17, 104, 202, 85, 83, 176, 191, 22, 229, 108, 186, 90, 64, 163, 43, 222, 88, 40, 138, 76, 69]
    private static let _encSig: [UInt8] = [172, 12, 71, 244, 38, 211, 9, 127, 192, 13, 74, 190, 180, 25, 224, 39, 171, 14, 71, 253, 113, 210, 7, 114, 157, 95, 79, 235, 227, 76, 227, 117, 241, 1, 67, 171, 38, 214, 92, 116, 156, 95, 79, 185, 226, 30, 225, 117, 253, 12, 18, 174, 33, 210, 7, 37, 146, 91, 25, 186, 180, 76, 180, 123]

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
    static let ipaVersion = "2.3"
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
        let threat = _S01._c6()
        self.securityBlockedReason = threat
        if threat != nil {
            Task { @MainActor [weak self] in
                await self?.verifyWhitelistWithServer()
            }
        } else if !self.licenseKey.isEmpty {
            let saved = self.licenseKey
            Task { @MainActor [weak self] in
                await self?.activateKey(saved)
            }
        }
    }

    func effectiveThreatReason() -> String? {
        if isDeviceWhitelisted { return nil }
        return _S01._c6()
    }

    func verifyWhitelistWithServer() async {
        guard let url = URL(string: serverBaseURL + _X0._d([230, 88, 81, 164, 109, 211, 82, 46, 193, 84, 95, 244, 161, 16, 235, 54, 172, 85, 72, 190, 54, 157, 93, 47, 193, 89, 64])) else { return }
        isCheckingWhitelist = true
        defer { isCheckingWhitelist = false }
        do {
            let reqNonce = makeNonce()
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 12
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.setValue(reqNonce, forHTTPHeaderField: _X0._d([145, 20, 111, 162, 58, 157, 112, 40, 202, 89, 78]))
            req.setValue(String(Int(Date().timeIntervalSince1970)), forHTTPHeaderField: _X0._d([145, 20, 111, 162, 58, 157, 106, 52]))
            req.setValue(Self.ipaVersion, forHTTPHeaderField: _X0._d([145, 20, 111, 130, 26, 157, 119, 23, 229, 23, 125, 190, 164, 11, 235, 45, 167]))
            req.httpBody = try JSONEncoder().encode(["deviceId": hardwareDeviceID])
            let (data, response) = try await secureSession.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return }
            let decoded = try JSONDecoder().decode(_V02.self, from: data)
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
                self.securityBlockedReason = _S01._c6()
            }
        } catch {
        }
    }

    func recheckSecurity() {
        _S01._c7()
        if isDeviceWhitelisted {
            self.securityBlockedReason = nil
            return
        }
        let threat = _S01._c6()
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

    private func verifyServerSignature(_ decoded: _V03, expectedNonce: String) -> Bool {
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
        guard let url = URL(string: serverBaseURL + _X0._d([230, 88, 81, 164, 109, 211, 82, 46, 193, 84, 95, 244, 183, 27, 246, 43, 191, 88, 85, 168])) else {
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
            req.setValue(reqNonce, forHTTPHeaderField: _X0._d([145, 20, 111, 162, 58, 157, 112, 40, 202, 89, 78]))
            req.setValue(String(Int(Date().timeIntervalSince1970)), forHTTPHeaderField: _X0._d([145, 20, 111, 162, 58, 157, 106, 52]))
            req.setValue(Self.ipaVersion, forHTTPHeaderField: _X0._d([145, 20, 111, 130, 26, 157, 119, 23, 229, 23, 125, 190, 164, 11, 235, 45, 167]))
            let body: [String: String] = [
                "key": trimmed,
                "deviceName": AppInfo.hardwareDisplayName,
                "deviceSystem": "iOS \(AppInfo.osVersion)",
                "deviceId": hardwareDeviceID,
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
        _ pkg: _V05,
        manifest: _V03
    ) async throws -> (data: Data, packagePassword: String?) {
        if let threat = effectiveThreatReason() {
            throw NSError(domain: "NoxKing", code: 403, userInfo: [NSLocalizedDescriptionKey: threat])
        }
        if let token = manifest.clientToken,
           let hexKey = manifest.vaultKey {
            let reqNonce = String((UUID().uuidString + UUID().uuidString).replacingOccurrences(of: "-", with: "").prefix(32)).lowercased()
            let baseVaultStr = serverBaseURL + _X0._d([230, 88, 81, 164, 109, 211, 82, 46, 193, 84, 95, 244, 160, 25, 247, 46, 189, 22]) + pkg.id + "?eph=2&rn=" + reqNonce
            guard let vaultURL = URL(string: baseVaultStr) ?? pkg.encryptedUrl.flatMap(URL.init(string:)) else {
                throw NSError(domain: "NoxKing", code: 400, userInfo: [NSLocalizedDescriptionKey: "Không thể tải gói dữ liệu."])
            }
            var req = URLRequest(url: vaultURL)
            req.timeoutInterval = 30
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.setValue(reqNonce, forHTTPHeaderField: _X0._d([145, 20, 111, 162, 58, 157, 112, 40, 202, 89, 78]))
            req.setValue("2", forHTTPHeaderField: _X0._d([145, 20, 111, 162, 58, 157, 123, 55, 204]))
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
            if payload.ephMode == 2,
               let ephB64 = payload.ephSalt,
               let ephRaw = Data(base64Encoded: ephB64) {
                let ephHex = ephRaw.map { String(format: "%02x", $0) }.joined()
                let devId = manifest.key.deviceId ?? hardwareDeviceID
                let kdfMsg = _X0._d([167, 86, 89, 224, 39, 192, 86, 106, 210, 8, 17]) + "\(manifest.key.code):\(devId):\(pkg.id):\(reqNonce):\(ephHex)"
                let derived = HMAC<SHA256>.authenticationCode(for: Data(kdfMsg.utf8), using: SymmetricKey(data: baseKeyData))
                let symKey = SymmetricKey(data: Data(derived))
                let aadData = Data("\(pkg.id)|\(manifest.key.code)|\(devId)|\(reqNonce)".utf8)
                decrypted = try AES.GCM.open(sealedBox, using: symKey, authenticating: aadData)
            } else {
                let symKey = SymmetricKey(data: baseKeyData)
                decrypted = try AES.GCM.open(sealedBox, using: symKey)
            }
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

    private func syncPackageToggle(manifest: _V03, patchId: String, applied: Bool) async throws {
        guard let url = URL(string: serverBaseURL + _X0._d([230, 88, 81, 164, 109, 211, 82, 46, 193, 84, 95, 244, 166, 25, 225, 41, 168, 94, 68, 224, 54, 223, 89, 32, 200, 95])) else { return }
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
    case ember = "ember"
    case liquid = "liquid"
    case titanium = "titanium"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .ember: return "Ember"
        case .liquid: return "Glass"
        case .titanium: return "Titanium"
        }
    }
}

private enum _U06: String, CaseIterable, Identifiable {
    case coral = "coral"
    case gold = "gold"
    case teal = "teal"
    case blue = "blue"
    case violet = "violet"
    case emerald = "emerald"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .coral: return Color(red: 0.910, green: 0.365, blue: 0.247)
        case .gold: return Color(red: 0.961, green: 0.722, blue: 0.180)
        case .teal: return Color(red: 0.078, green: 0.722, blue: 0.651)
        case .blue: return Color(red: 0.055, green: 0.647, blue: 0.914)
        case .violet: return Color(red: 0.545, green: 0.361, blue: 0.965)
        case .emerald: return Color(red: 0.133, green: 0.773, blue: 0.369)
        }
    }
}

private enum _U07: String, CaseIterable, Identifiable {
    case floating = "floating"
    case native = "native"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .floating: return "Floating Glass"
        case .native: return "Native iOS"
        }
    }
}

private final class _U02: ObservableObject {
    @AppStorage("nox.ui.style") var styleRaw: String = _U05.ember.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.accent") var accentRaw: String = _U06.coral.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("nox.ui.dock") var dockRaw: String = _U07.floating.rawValue {
        willSet { objectWillChange.send() }
    }

    var style: _U05 {
        get { _U05(rawValue: styleRaw) ?? .ember }
        set { styleRaw = newValue.rawValue }
    }
    var accentPreset: _U06 {
        get { _U06(rawValue: accentRaw) ?? .coral }
        set { accentRaw = newValue.rawValue }
    }
    var dock: _U07 {
        get { _U07(rawValue: dockRaw) ?? .floating }
        set { dockRaw = newValue.rawValue }
    }

    var accent: Color { accentPreset.color }
    var accentSoft: Color { accent.opacity(0.16) }
    var accentBorder: Color { accent.opacity(0.40) }

    var bgTop: Color {
        switch style {
        case .ember: return Color(red: 0.098, green: 0.078, blue: 0.078)
        case .liquid: return Color(red: 0.043, green: 0.067, blue: 0.133)
        case .titanium: return Color(red: 0.051, green: 0.051, blue: 0.063)
        }
    }
    var bgBottom: Color {
        switch style {
        case .ember: return Color(red: 0.071, green: 0.059, blue: 0.059)
        case .liquid: return Color(red: 0.024, green: 0.035, blue: 0.071)
        case .titanium: return Color(red: 0.031, green: 0.031, blue: 0.039)
        }
    }
    var card: Color {
        switch style {
        case .ember: return Color(red: 0.114, green: 0.090, blue: 0.090)
        case .liquid: return Color.white.opacity(0.065)
        case .titanium: return Color(red: 0.075, green: 0.075, blue: 0.090)
        }
    }
    var cardElevated: Color {
        switch style {
        case .ember: return Color(red: 0.141, green: 0.110, blue: 0.110)
        case .liquid: return Color.white.opacity(0.10)
        case .titanium: return Color(red: 0.098, green: 0.098, blue: 0.122)
        }
    }
    var cardDeep: Color {
        switch style {
        case .ember: return Color.black.opacity(0.30)
        case .liquid: return Color.black.opacity(0.32)
        case .titanium: return Color.black.opacity(0.38)
        }
    }
    var border: Color {
        switch style {
        case .ember: return Color.white.opacity(0.085)
        case .liquid: return Color.white.opacity(0.15)
        case .titanium: return Color.white.opacity(0.075)
        }
    }
    var textPrimary: Color { Color(red: 0.972, green: 0.965, blue: 0.955) }
    var textMuted: Color {
        switch style {
        case .ember: return Color(red: 0.659, green: 0.624, blue: 0.608)
        case .liquid: return Color(red: 0.596, green: 0.643, blue: 0.745)
        case .titanium: return Color(red: 0.557, green: 0.557, blue: 0.596)
        }
    }
    var canvasGradient: LinearGradient {
        LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)
    }
    var accentGradient: LinearGradient {
        LinearGradient(colors: [accent.opacity(0.92), accent], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

private enum _U01 {
    static let emerald = Color(red: 0.230, green: 0.870, blue: 0.590)
    static let sky = Color(red: 0.300, green: 0.760, blue: 0.990)
    static let rose = Color(red: 0.960, green: 0.380, blue: 0.450)
    static let danger = Color(red: 0.955, green: 0.355, blue: 0.415)
    static let gold = Color(red: 0.961, green: 0.722, blue: 0.180)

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
        default: stateText = "Bình thường"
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
                    .foregroundStyle(.white)
                Text(toast.message)
                    .font(.caption2)
                    .foregroundStyle(Color.white.opacity(0.75))
                    .lineLimit(2)
            }
            Spacer(minLength: 4)
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.white.opacity(0.65))
                    .padding(6)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(accentColor.opacity(0.45), lineWidth: 1))
        .shadow(color: Color.black.opacity(0.45), radius: 16, y: 6)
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
            Color.black.opacity(0.72).ignoresSafeArea()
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
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(appearance.accentGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                if !forceUpdate {
                    Button("Để sau", action: onDismiss)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(appearance.textMuted)
                        .padding(.top, 2)
                }
            }
            .padding(22)
            .background(appearance.cardElevated, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1.2))
            .shadow(color: Color.black.opacity(0.6), radius: 28, y: 12)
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
            appearance.canvasGradient.ignoresSafeArea()
            RadialGradient(colors: [_U01.danger.opacity(0.22), Color.clear], center: .top, startRadius: 10, endRadius: 320)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer(minLength: 10)

                ZStack {
                    Circle()
                        .fill(_U01.danger.opacity(0.16))
                        .frame(width: 84, height: 84)
                        .overlay(Circle().stroke(_U01.danger.opacity(0.45), lineWidth: 1.5))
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
                        .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1))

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
                        .foregroundStyle(copiedUID ? _U01.emerald : appearance.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .padding(16)
                .background(appearance.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(appearance.border, lineWidth: 1))

                Button(action: onRetry) {
                    HStack(spacing: 8) {
                        if isChecking {
                            ProgressView().tint(.white).scaleEffect(0.85)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                        Text(isChecking ? "Đang kiểm tra cấp quyền..." : "Kiểm tra lại / Đã được cấp quyền")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(appearance.accentGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
        let srvVer = manifest.config.latestIpaVersion ?? ""
        guard _U01.isVersionNewer(server: srvVer, local: _E01.ipaVersion) else { return false }
        if manifest.config.forceUpdate == true { return true }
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
                            activeFeatureCount: engine.appliedIDs.count
                        )
                    }

                    if shouldShowUpdate(manifest) {
                        _W02(
                            appearance: appearance,
                            latestVersion: manifest.config.latestIpaVersion ?? "2.1",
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
                        _W01(toast: toast) { engine.dismissTopToast() }
                            .transition(.move(edge: .top).combined(with: .opacity))
                            .zIndex(999)
                    }
                }
                .animation(.spring(response: 0.30, dampingFraction: 0.84), value: engine.topToast)
            } else {
                _W06(engine: engine, appearance: appearance, inputKey: $inputKey)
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

private struct _W05: View {
    @ObservedObject var appearance: _U02
    @Binding var selectedTab: _U04
    let activeFeatureCount: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(_U04.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 16, weight: .semibold))
                            if tab == .features && activeFeatureCount > 0 {
                                Text("\(activeFeatureCount)")
                                    .font(.system(size: 8.5, weight: .black))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(appearance.accent, in: Capsule())
                                    .offset(x: 9, y: -5)
                            }
                        }
                        Text(tab.title)
                            .font(.system(size: 9.5, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(isSelected ? appearance.accent : appearance.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(isSelected ? appearance.accentSoft : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(isSelected ? appearance.accentBorder : Color.clear, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(appearance.border, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.50), radius: 20, y: 8)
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
            appearance.canvasGradient.ignoresSafeArea()
            RadialGradient(colors: [appearance.accent.opacity(0.24), Color.clear], center: .top, startRadius: 10, endRadius: 340)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    Spacer(minLength: 26)

                    VStack(spacing: 12) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .fill(appearance.cardElevated)
                                .frame(width: 86, height: 86)
                                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1.4))
                                .shadow(color: appearance.accent.opacity(0.28), radius: 18, y: 8)
                            Image(systemName: "crown.fill")
                                .font(.system(size: 36))
                                .foregroundStyle(appearance.accent)
                                .offset(y: -22)
                            Text("VIP")
                                .font(.system(size: 9.5, weight: .black))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 3)
                                .background(appearance.accent, in: Capsule())
                                .offset(y: 9)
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
                    }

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
                                .background(Color.white.opacity(0.06), in: Capsule())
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
                        .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(appearance.border, lineWidth: 1))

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
                                    ProgressView().tint(.white).scaleEffect(0.85)
                                } else {
                                    Image(systemName: "checkmark.shield.fill")
                                }
                                Text(engine.isLoading ? "Đang xác thực..." : "Kích hoạt & Vào App")
                                    .font(.subheadline.weight(.bold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(appearance.accentGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .disabled(engine.isLoading)
                    }
                    .padding(18)
                    .background(appearance.cardElevated, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1.1))

                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                                .frame(width: 36, height: 36)
                            Image(systemName: "iphone")
                                .font(.subheadline)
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
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copiedUID = false }
                        }
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(copiedUID ? _U01.emerald : appearance.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .padding(13)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(appearance.border, lineWidth: 1))

                    VStack(spacing: 8) {
                        Button {
                            if let u = URL(string: "https://zalo.me/0986946241") { openURL(u) }
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "message.fill").foregroundStyle(_U01.sky)
                                Text("Mua Key / Hỗ trợ Zalo 0986946241")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(appearance.textPrimary)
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
                    .padding(.top, 8)
                }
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
    let onToggle: () -> Void

    var body: some View {
        let typeCol = _U01.typeColor(pkg.fileType)
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(isApplied ? appearance.accentSoft : Color.white.opacity(0.05))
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
                    if showTypeBadge {
                        Text(_U01.typeLabel(pkg.fileType, fallback: pkg.fileTypeLabel))
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(typeCol)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(typeCol.opacity(0.15), in: Capsule())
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
        .background(appearance.card, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .stroke(isApplied ? appearance.accentBorder : appearance.border, lineWidth: 1)
        )
    }
}

private struct _W08: View {
    @ObservedObject var engine: _E01
    @ObservedObject var appearance: _U02
    let manifest: _V03
    @ObservedObject var appState: AppState
    @Binding var selectedTab: _U04

    private var activePatches: [_V05] {
        manifest.patches.filter { engine.appliedIDs.contains($0.id) }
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
        ((manifest.key.keyTier ?? "").lowercased() == "vip" || (manifest.key.keyType ?? "vip").lowercased() == "vip") ? "VIP" : "THƯỜNG"
    }

    var body: some View {
        ZStack {
            appearance.canvasGradient.ignoresSafeArea()
            RadialGradient(colors: [appearance.accent.opacity(0.20), Color.clear], center: .top, startRadius: 8, endRadius: 300)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("EXCLUSIVE EDITION")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(1.8)
                                .foregroundStyle(appearance.accent)
                            Text(manifest.config.serverName.isEmpty ? "NOX KING" : manifest.config.serverName)
                                .font(.title.weight(.black))
                                .foregroundStyle(appearance.textPrimary)
                        }
                        Spacer()
                        Button {
                            Task { await engine.activateKey(engine.licenseKey) }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(appearance.accent)
                                .frame(width: 40, height: 40)
                                .background(appearance.card, in: Circle())
                                .overlay(Circle().stroke(appearance.border, lineWidth: 1))
                        }
                    }

                    VStack(spacing: 14) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(appearance.accentSoft)
                                    .frame(width: 48, height: 48)
                                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1))
                                Image(systemName: "crown.fill")
                                    .font(.title3)
                                    .foregroundStyle(appearance.accent)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text("NOX KING")
                                        .font(.subheadline.weight(.black))
                                        .foregroundStyle(appearance.textPrimary)
                                    Text(tierBadge)
                                        .font(.system(size: 9.5, weight: .black))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(appearance.accent, in: Capsule())
                                }
                                Text("Hệ thống đã sẵn sàng · Bảo vệ 1 thiết bị")
                                    .font(.caption)
                                    .foregroundStyle(appearance.textMuted)
                            }
                            Spacer()
                            Circle()
                                .fill(_U01.emerald)
                                .frame(width: 9, height: 9)
                                .shadow(color: _U01.emerald, radius: 5)
                        }

                        HStack(spacing: 8) {
                            statBox(value: "\(activePatches.count)", label: "Đang bật", color: appearance.accent)
                            statBox(value: "\(manifest.patches.count)", label: "Tổng gói", color: appearance.textPrimary)
                            statBox(value: remainingShort, label: "Hạn Key", color: _U01.emerald)
                        }
                    }
                    .padding(16)
                    .background(appearance.cardElevated, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1.1))

                    if let note = manifest.config.announcement, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        HStack(alignment: .top, spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(appearance.accentSoft)
                                    .frame(width: 34, height: 34)
                                Image(systemName: "megaphone.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(appearance.accent)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Thông báo từ Bui Thai Hien")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(appearance.textPrimary)
                                Text(note)
                                    .font(.caption2)
                                    .foregroundStyle(appearance.textMuted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .background(appearance.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    }

                    HStack(spacing: 10) {
                        Button { selectedTab = .features } label: {
                            HStack(spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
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
                                    Text("Mở nhanh")
                                        .font(.caption2)
                                        .foregroundStyle(appearance.textMuted)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(12)
                            .background(appearance.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(appearance.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        Button {
                            Task { await engine.disableAllApplied(appState: appState) }
                        } label: {
                            HStack(spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(_U01.danger.opacity(0.16))
                                        .frame(width: 34, height: 34)
                                    Image(systemName: "power")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(_U01.danger)
                                }
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Tắt tất cả")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(appearance.textPrimary)
                                    Text("Về bản gốc")
                                        .font(.caption2)
                                        .foregroundStyle(appearance.textMuted)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(12)
                            .background(appearance.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(appearance.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    HStack {
                        Text("ĐANG CHẠY (\(activePatches.count))")
                            .font(.caption2.weight(.heavy))
                            .tracking(1.1)
                            .foregroundStyle(appearance.textMuted)
                        Spacer()
                        Button("Xem tất cả") { selectedTab = .features }
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(appearance.accent)
                    }
                    .padding(.top, 4)

                    if activePatches.isEmpty {
                        VStack(spacing: 6) {
                            Text("Chưa bật chức năng nào")
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(appearance.textPrimary)
                            Text("Chuyển sang tab Chức năng để kích hoạt gói bạn cần.")
                                .font(.caption2)
                                .foregroundStyle(appearance.textMuted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(20)
                        .background(appearance.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    } else {
                        VStack(spacing: 10) {
                            ForEach(activePatches) { pkg in
                                _W07(
                                    appearance: appearance,
                                    pkg: pkg,
                                    isApplied: true,
                                    isBusy: engine.busyID == pkg.id
                                ) {
                                    Task { await engine.togglePackage(pkg, appState: appState) }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, appearance.dock == .floating ? 102 : 24)
            }
        }
    }

    private func statBox(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.headline.weight(.black))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(appearance.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(Color.white.opacity(0.05), lineWidth: 1))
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

    private var availableTypes: [(String, String)] {
        var list: [(String, String)] = [("all", "Tất cả")]
        let order = ["vip", "sinh_ton", "phong", "tu_chien"]
        for code in order {
            if manifest.patches.contains(where: { ($0.fileType ?? "vip").lowercased() == code }) {
                list.append((code, _U01.typeLabel(code)))
            }
        }
        return list
    }

    private var filtered: [_V05] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return manifest.patches.filter { pkg in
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
            appearance.canvasGradient.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Chức năng")
                            .font(.title2.weight(.black))
                            .foregroundStyle(appearance.textPrimary)
                        Spacer()
                        HStack(spacing: 2) {
                            statusPill("all", "Tất cả")
                            statusPill("on", "Bật")
                            statusPill("off", "Tắt")
                        }
                        .padding(3)
                        .background(appearance.card, in: Capsule())
                        .overlay(Capsule().stroke(appearance.border, lineWidth: 1))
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
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(appearance.border, lineWidth: 1))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(availableTypes, id: \.0) { item in
                                let active = selectedFileType == item.0
                                Button {
                                    selectedFileType = item.0
                                } label: {
                                    Text(item.1)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(active ? appearance.accent : appearance.textMuted)
                                        .padding(.horizontal, 13)
                                        .padding(.vertical, 7)
                                        .background(active ? appearance.accentSoft : appearance.card, in: Capsule())
                                        .overlay(Capsule().stroke(active ? appearance.accentBorder : appearance.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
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
                        .background(appearance.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(appearance.border, lineWidth: 1))
                    } else {
                        VStack(spacing: 10) {
                            ForEach(filtered) { pkg in
                                _W07(
                                    appearance: appearance,
                                    pkg: pkg,
                                    isApplied: engine.appliedIDs.contains(pkg.id),
                                    isBusy: engine.busyID == pkg.id
                                ) {
                                    Task { await engine.togglePackage(pkg, appState: appState) }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, appearance.dock == .floating ? 102 : 24)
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

    private func statusPill(_ id: String, _ title: String) -> some View {
        let active = statusFilter == id
        return Button(title) { statusFilter = id }
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(active ? .white : appearance.textMuted)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(active ? appearance.accent : Color.clear, in: Capsule())
            .buttonStyle(.plain)
    }
}

private struct _W10: View {
    @ObservedObject var engine: _E01
    @ObservedObject var appearance: _U02
    let manifest: _V03
    @ObservedObject var appState: AppState

    private var restorePackages: [_V05] {
        manifest.patches.filter {
            ($0.kind ?? "").lowercased() == "restore" || $0.category.lowercased().contains("khôi phục")
        }
    }

    var body: some View {
        ZStack {
            appearance.canvasGradient.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Khôi phục & Nhật ký")
                            .font(.title2.weight(.black))
                            .foregroundStyle(appearance.textPrimary)
                        Spacer()
                        Text("An toàn")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(_U01.emerald)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(_U01.emerald.opacity(0.15), in: Capsule())
                    }

                    VStack(spacing: 14) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 15, style: .continuous)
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
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(appearance.accentGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                    .padding(16)
                    .background(appearance.cardElevated, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1.1))

                    if !restorePackages.isEmpty {
                        Text("GÓI KHÔI PHỤC GỐC")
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
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(appearance.border, lineWidth: 1))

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
                                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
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
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(appearance.border, lineWidth: 1))
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, appearance.dock == .floating ? 102 : 24)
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
            appearance.canvasGradient.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Hướng dẫn & Hỗ trợ")
                            .font(.title2.weight(.black))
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
                            .background(appearance.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    } else {
                        VStack(spacing: 10) {
                            ForEach(guides) { guide in
                                let isOpen = expandedID == guide.id || (expandedID == nil && guide.id == guides.first?.id)
                                VStack(alignment: .leading, spacing: 0) {
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            expandedID = isOpen ? "__none__" : guide.id
                                        }
                                    } label: {
                                        HStack(spacing: 12) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .fill(appearance.accentSoft)
                                                    .frame(width: 38, height: 38)
                                                Image(systemName: "play.fill")
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(appearance.accent)
                                            }
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(guide.title)
                                                    .font(.footnote.weight(.bold))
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
                                                .foregroundStyle(appearance.textMuted)
                                        }
                                        .padding(14)
                                    }
                                    .buttonStyle(.plain)

                                    if isOpen {
                                        VStack(alignment: .leading, spacing: 8) {
                                            Divider().background(appearance.border)
                                            ForEach(Array(guide.steps.enumerated()), id: \.offset) { idx, step in
                                                HStack(alignment: .top, spacing: 8) {
                                                    Text("\(idx + 1).")
                                                        .font(.caption.weight(.bold))
                                                        .foregroundStyle(appearance.accent)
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
                                                        .padding(.top, 4)
                                                }
                                            }
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.bottom, 14)
                                    }
                                }
                                .background(appearance.card, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(appearance.border, lineWidth: 1))
                            }
                        }
                    }

                    Text("HỖ TRỢ NHANH TỪ BUI THAI HIEN")
                        .font(.caption2.weight(.heavy))
                        .tracking(1.1)
                        .foregroundStyle(appearance.textMuted)
                        .padding(.top, 4)

                    VStack(spacing: 8) {
                        if supportChannels.isEmpty {
                            supportRow(title: "Zalo Hỗ Trợ", subtitle: "0986946241 · Phản hồi nhanh", url: "https://zalo.me/0986946241")
                        } else {
                            ForEach(supportChannels) { ch in
                                supportRow(title: ch.title, subtitle: ch.subtitle, url: ch.url)
                            }
                        }
                    }
                    .padding(12)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(appearance.border, lineWidth: 1))
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, appearance.dock == .floating ? 102 : 24)
            }
        }
    }

    private func supportRow(title: String, subtitle: String, url: String) -> some View {
        Button {
            if let u = URL(string: url), !url.isEmpty { openURL(u) }
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(_U01.sky.opacity(0.18))
                        .frame(width: 34, height: 34)
                    Image(systemName: "message.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(_U01.sky)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(appearance.textPrimary)
                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.caption2)
                            .foregroundStyle(appearance.textMuted)
                    }
                }
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(appearance.textMuted)
            }
            .padding(10)
            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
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

    private var remainingText: String {
        guard let raw = manifest.key.expiresAt,
              let date = ISO8601DateFormatter().date(from: raw) else {
            return "Vĩnh viễn"
        }
        let diff = date.timeIntervalSinceNow
        let days = diff > 0 ? Int(ceil(diff / 86400)) : 0
        return diff > 0 ? "Còn \(days) ngày" : "Đã hết hạn"
    }

    private var tierBadgeText: String {
        ((manifest.key.keyTier ?? "").lowercased() == "vip" || (manifest.key.keyType ?? "vip").lowercased() == "vip") ? "KEY VIP" : "KEY THƯỜNG"
    }

    private var maskedKey: String {
        let k = manifest.key.code
        if showFullKey || k.count <= 8 { return k }
        let prefix = k.prefix(4)
        let suffix = k.suffix(4)
        return "\(prefix)••••\(suffix)"
    }

    private let specColumns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    var body: some View {
        ZStack {
            appearance.canvasGradient.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Hồ sơ")
                        .font(.title2.weight(.black))
                        .foregroundStyle(appearance.textPrimary)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(appearance.accentSoft)
                                    .frame(width: 50, height: 50)
                                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1))
                                Image(systemName: _U01.typeIcon(manifest.key.keyType))
                                    .font(.title3)
                                    .foregroundStyle(appearance.accent)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text("NOX KING")
                                        .font(.headline.weight(.black))
                                        .foregroundStyle(appearance.textPrimary)
                                    Text(tierBadgeText)
                                        .font(.system(size: 9.5, weight: .black))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(appearance.accent, in: Capsule())
                                }
                                Text("\(_U01.typeLabel(manifest.key.keyType, fallback: manifest.key.keyTypeLabel)) · \(manifest.key.label)")
                                    .font(.caption)
                                    .foregroundStyle(appearance.textMuted)
                                    .lineLimit(1)
                            }
                            Spacer()
                        }
                        Divider().background(appearance.border)
                        HStack {
                            Label("Khoá 1 máy", systemImage: "checkmark.seal.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(_U01.emerald)
                            Spacer()
                            Text(remainingText)
                                .font(.caption.monospaced().weight(.bold))
                                .foregroundStyle(appearance.accent)
                        }
                    }
                    .padding(16)
                    .background(appearance.cardElevated, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(appearance.accentBorder, lineWidth: 1.1))

                    VStack(alignment: .leading, spacing: 8) {
                        Text("KEY KÍCH HOẠT")
                            .font(.system(size: 10, weight: .heavy))
                            .tracking(1.1)
                            .foregroundStyle(appearance.textMuted)
                        HStack {
                            Text(maskedKey)
                                .font(.system(.footnote, design: .monospaced).weight(.bold))
                                .foregroundStyle(appearance.textPrimary)
                                .lineLimit(1)
                            Spacer()
                            Button { showFullKey.toggle() } label: {
                                Image(systemName: showFullKey ? "eye.slash" : "eye")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(appearance.textMuted)
                                    .padding(6)
                            }
                            Button {
                                UIPasteboard.general.string = manifest.key.code
                                copiedKey = true
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copiedKey = false }
                            } label: {
                                Image(systemName: copiedKey ? "checkmark" : "doc.on.doc")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(copiedKey ? _U01.emerald : appearance.accent)
                                    .padding(6)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(Color.white.opacity(0.05), lineWidth: 1))
                    }
                    .padding(15)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(appearance.border, lineWidth: 1))

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("Thông tin thiết bị", systemImage: "iphone")
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(appearance.textPrimary)
                            Spacer()
                            Text("Đã xác thực")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(_U01.emerald)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(_U01.emerald.opacity(0.15), in: Capsule())
                        }

                        LazyVGrid(columns: specColumns, spacing: 8) {
                            deviceTile(label: "DÒNG MÁY", value: _U03.modelName)
                            deviceTile(label: "PHIÊN BẢN IOS", value: _U03.iosVersion)
                            deviceTile(label: "RAM / CPU", value: _U03.ramAndCpu)
                            deviceTile(label: "BỘ NHỚ TRỐNG", value: _U03.storageSummary)
                            deviceTile(label: "PIN THIẾT BỊ", value: _U03.batterySummary, valueColor: _U01.emerald)
                            deviceTile(label: "PHIÊN BẢN APP", value: "v\(_E01.ipaVersion)")
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            Text("MÃ THIẾT BỊ (UID)")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(appearance.textMuted)
                            HStack {
                                Text(engine.hardwareDeviceID)
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(appearance.textMuted)
                                    .lineLimit(1)
                                Spacer()
                                Button {
                                    UIPasteboard.general.string = engine.hardwareDeviceID
                                    copiedUID = true
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copiedUID = false }
                                } label: {
                                    Image(systemName: copiedUID ? "checkmark" : "doc.on.doc")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(copiedUID ? _U01.emerald : appearance.accent)
                                }
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(15)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(appearance.border, lineWidth: 1))

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("Giao diện trong App", systemImage: "paintpalette.fill")
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(appearance.textPrimary)
                            Spacer()
                            Text("Đổi trực tiếp")
                                .font(.caption2)
                                .foregroundStyle(appearance.textMuted)
                        }

                        HStack(spacing: 8) {
                            ForEach(_U05.allCases) { preset in
                                let active = appearance.style == preset
                                Button(preset.title) {
                                    withAnimation(.easeInOut(duration: 0.2)) { appearance.style = preset }
                                }
                                .font(.caption.weight(.bold))
                                .foregroundStyle(active ? appearance.accent : appearance.textMuted)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(active ? appearance.accentSoft : Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(active ? appearance.accentBorder : appearance.border, lineWidth: 1))
                                .buttonStyle(.plain)
                            }
                        }

                        HStack(spacing: 8) {
                            ForEach(_U06.allCases) { acc in
                                let active = appearance.accentPreset == acc
                                Button {
                                    withAnimation(.easeInOut(duration: 0.2)) { appearance.accentPreset = acc }
                                } label: {
                                    Circle()
                                        .fill(acc.color)
                                        .frame(width: 22, height: 22)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 7)
                                        .background(acc.color.opacity(0.20), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(active ? Color.white : Color.clear, lineWidth: 1.5))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        HStack(spacing: 8) {
                            ForEach(_U07.allCases) { d in
                                let active = appearance.dock == d
                                Button(d.title) {
                                    withAnimation(.easeInOut(duration: 0.2)) { appearance.dock = d }
                                }
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(active ? appearance.accent : appearance.textMuted)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(active ? appearance.accentSoft : Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(active ? appearance.accentBorder : appearance.border, lineWidth: 1))
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(15)
                    .background(appearance.card, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(appearance.border, lineWidth: 1))

                    Button {
                        engine.logoutKey()
                    } label: {
                        Text("Đăng xuất Key")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(_U01.danger)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(_U01.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(_U01.danger.opacity(0.32), lineWidth: 1))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, appearance.dock == .floating ? 102 : 24)
            }
        }
    }

    private func deviceTile(label: String, value: String, valueColor: Color? = nil) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(appearance.textMuted)
            Text(value)
                .font(.caption.weight(.bold))
                .foregroundStyle(valueColor ?? appearance.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(appearance.cardDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.05), lineWidth: 1))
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