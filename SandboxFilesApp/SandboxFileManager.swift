import Foundation
import SwiftUI
import UniformTypeIdentifiers

enum SandboxSortOption: String, CaseIterable, Identifiable {
    case name = "Tên"
    case modifiedDate = "Ngày sửa"
    case size = "Dung lượng"

    var id: String { rawValue }
}

struct SandboxFileItem: Identifiable, Hashable {
    let id: URL
    let name: String
    let isDirectory: Bool
    let size: Int64
    let modifiedAt: Date?

    var url: URL { id }

    var fileExtension: String {
        url.pathExtension.lowercased()
    }

    var isTextEditable: Bool {
        guard !isDirectory else { return false }
        let editableExts: Set<String> = [
            "txt", "json", "plist", "xml", "md", "log", "csv", "ini", "cfg", "yaml", "yml"
        ]
        return editableExts.contains(fileExtension)
    }
}

/// FileDocument wrapper để xuất bất kỳ tệp nào trong Sandbox qua `.fileExporter`.
struct ExportedSandboxDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.data, .item] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// Trình quản lý tệp chuẩn Apple App Sandbox, tương thích iOS 15+ đến các bản iOS mới nhất.
@MainActor
final class SandboxFileManager: ObservableObject {
    let currentDirectoryURL: URL

    @Published private(set) var items: [SandboxFileItem] = []
    @Published var sortOption: SandboxSortOption = .name {
        didSet { sortItems() }
    }
    @Published var searchText: String = ""
    @Published var statusMessage: String?
    @Published var errorMessage: String?
    @Published var isWorking: Bool = false

    private let fm = FileManager.default

    init(directoryURL: URL) {
        self.currentDirectoryURL = directoryURL
        if !fm.fileExists(atPath: directoryURL.path) {
            try? fm.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        }
    }

    var filteredItems: [SandboxFileItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return items }
        return items.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var relativePathDisplay: String {
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let docsPath = docs.standardizedFileURL.path
        let curPath = currentDirectoryURL.standardizedFileURL.path
        if curPath.hasPrefix(docsPath) {
            let suffix = String(curPath.dropFirst(docsPath.count))
            return "Documents" + (suffix.isEmpty ? "" : suffix)
        }
        return currentDirectoryURL.lastPathComponent
    }

    func reload() {
        do {
            let keys: [URLResourceKey] = [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey]
            let urls = try fm.contentsOfDirectory(
                at: currentDirectoryURL,
                includingPropertiesForKeys: keys,
                options: [.skipsHiddenFiles]
            )

            self.items = urls.compactMap { url in
                let values = try? url.resourceValues(forKeys: Set(keys))
                return SandboxFileItem(
                    id: url,
                    name: url.lastPathComponent,
                    isDirectory: values?.isDirectory ?? false,
                    size: Int64(values?.fileSize ?? 0),
                    modifiedAt: values?.contentModificationDate
                )
            }
            sortItems()
            self.errorMessage = nil
        } catch {
            self.errorMessage = "Không thể đọc thư mục: \(error.localizedDescription)"
        }
    }

    private func sortItems() {
        items.sort { lhs, rhs in
            if lhs.isDirectory != rhs.isDirectory {
                return lhs.isDirectory && !rhs.isDirectory
            }
            switch sortOption {
            case .name:
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            case .modifiedDate:
                let d1 = lhs.modifiedAt ?? .distantPast
                let d2 = rhs.modifiedAt ?? .distantPast
                return d1 > d2
            case .size:
                if lhs.size != rhs.size {
                    return lhs.size > rhs.size
                }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
        }
    }

    /// Nhập tệp người dùng chọn từ `.fileImporter` vào thư mục Sandbox hiện tại.
    /// Xử lý đúng Security-Scoped Resource để tránh lỗi Sandbox "Operation not permitted".
    func importFiles(from urls: [URL]) {
        var importedCount = 0
        for sourceURL in urls {
            let didAccess = sourceURL.startAccessingSecurityScopedResource()
            defer {
                if didAccess {
                    sourceURL.stopAccessingSecurityScopedResource()
                }
            }

            let destinationURL = uniqueDestinationURL(for: sourceURL.lastPathComponent)
            do {
                try fm.copyItem(at: sourceURL, to: destinationURL)
                importedCount += 1
            } catch {
                self.errorMessage = "Lỗi nhập \(sourceURL.lastPathComponent): \(error.localizedDescription)"
            }
        }
        if importedCount > 0 {
            self.statusMessage = "Đã nhập \(importedCount) mục vào Sandbox."
        }
        reload()
    }

    func createFolder(named rawName: String) {
        let safeName = sanitizeName(rawName)
        guard !safeName.isEmpty else { return }

        let target = uniqueDestinationURL(for: safeName)
        do {
            try fm.createDirectory(at: target, withIntermediateDirectories: true)
            self.statusMessage = "Đã tạo thư mục \"\(target.lastPathComponent)\"."
            reload()
        } catch {
            self.errorMessage = "Không thể tạo thư mục: \(error.localizedDescription)"
        }
    }

    func createTextFile(named rawName: String, content: String = "") {
        var safeName = sanitizeName(rawName)
        guard !safeName.isEmpty else { return }
        if (safeName as NSString).pathExtension.isEmpty {
            safeName += ".txt"
        }

        let target = uniqueDestinationURL(for: safeName)
        do {
            try Data(content.utf8).write(to: target, options: .atomic)
            self.statusMessage = "Đã tạo tệp \"\(target.lastPathComponent)\"."
            reload()
        } catch {
            self.errorMessage = "Không thể tạo tệp: \(error.localizedDescription)"
        }
    }

    func rename(_ item: SandboxFileItem, to rawName: String) {
        let safeName = sanitizeName(rawName)
        guard !safeName.isEmpty, safeName != item.name else { return }

        let destination = currentDirectoryURL.appendingPathComponent(safeName)
        if fm.fileExists(atPath: destination.path) {
            self.errorMessage = "Tên \"\(safeName)\" đã tồn tại."
            return
        }

        do {
            try fm.moveItem(at: item.url, to: destination)
            self.statusMessage = "Đã đổi tên thành \"\(safeName)\"."
            reload()
        } catch {
            self.errorMessage = "Không thể đổi tên: \(error.localizedDescription)"
        }
    }

    func duplicate(_ item: SandboxFileItem) {
        let destination = uniqueDestinationURL(for: item.name)
        do {
            try fm.copyItem(at: item.url, to: destination)
            self.statusMessage = "Đã nhân bản thành \"\(destination.lastPathComponent)\"."
            reload()
        } catch {
            self.errorMessage = "Không thể nhân bản: \(error.localizedDescription)"
        }
    }

    func delete(_ item: SandboxFileItem) {
        do {
            try fm.removeItem(at: item.url)
            self.statusMessage = "Đã xóa \"\(item.name)\"."
            reload()
        } catch {
            self.errorMessage = "Không thể xóa \(item.name): \(error.localizedDescription)"
        }
    }

    /// Nén tệp hoặc thư mục thành file `.zip` ngay trong Sandbox bằng NSFileCoordinator gốc của iOS.
    func compressToZip(_ item: SandboxFileItem) {
        isWorking = true
        let sourceURL = item.url
        let baseName = item.isDirectory
            ? item.name
            : (item.name as NSString).deletingPathExtension
        let zipDestination = uniqueDestinationURL(for: "\(baseName).zip")

        Task.detached(priority: .userInitiated) {
            var coordinatorError: NSError?
            var copyError: Error?

            let coordinator = NSFileCoordinator()
            coordinator.coordinate(readingItemAt: sourceURL, options: [.forUploading], error: &coordinatorError) { tempZipURL in
                do {
                    try FileManager.default.copyItem(at: tempZipURL, to: zipDestination)
                } catch {
                    copyError = error
                }
            }

            let finalError = copyError ?? coordinatorError
            await MainActor.run {
                self.isWorking = false
                if let finalError {
                    self.errorMessage = "Không thể nén ZIP: \(finalError.localizedDescription)"
                } else {
                    self.statusMessage = "Đã nén thành \"\(zipDestination.lastPathComponent)\"."
                    self.reload()
                }
            }
        }
    }

    /// Tải tệp từ đường dẫn HTTPS hợp lệ về thư mục Sandbox hiện tại.
    func downloadFile(from urlString: String) async {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http" else {
            self.errorMessage = "URL không hợp lệ (cần bắt đầu bằng https://)."
            return
        }

        isWorking = true
        defer { isWorking = false }

        do {
            let (tempURL, response) = try await URLSession.shared.download(from: url)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                self.errorMessage = "Máy chủ trả về mã lỗi HTTP \(http.statusCode)."
                return
            }

            let suggested = response.suggestedFilename ?? url.lastPathComponent
            let cleanName = sanitizeName(suggested.isEmpty ? "downloaded_file" : suggested)
            let destination = uniqueDestinationURL(for: cleanName)

            try fm.moveItem(at: tempURL, to: destination)
            self.statusMessage = "Đã tải về \"\(destination.lastPathComponent)\"."
            reload()
        } catch {
            self.errorMessage = "Lỗi tải tệp: \(error.localizedDescription)"
        }
    }

    func prepareExportDocument(for item: SandboxFileItem) -> ExportedSandboxDocument? {
        guard !item.isDirectory else {
            self.errorMessage = "Hãy nén thư mục thành ZIP trước khi xuất."
            return nil
        }
        do {
            let data = try Data(contentsOf: item.url)
            return ExportedSandboxDocument(data: data)
        } catch {
            self.errorMessage = "Không thể đọc tệp để xuất: \(error.localizedDescription)"
            return nil
        }
    }

    static func loadEditableText(from url: URL) throws -> String {
        let data = try Data(contentsOf: url)
        if url.pathExtension.lowercased() == "plist" {
            let obj = try PropertyListSerialization.propertyList(from: data, options: [], format: nil)
            let xmlData = try PropertyListSerialization.data(fromPropertyList: obj, format: .xml, options: 0)
            if let xmlString = String(data: xmlData, encoding: .utf8) {
                return xmlString
            }
        }
        if let utf8 = String(data: data, encoding: .utf8) {
            return utf8
        }
        throw NSError(
            domain: "SandboxFileManager",
            code: 1001,
            userInfo: [NSLocalizedDescriptionKey: "Tệp không phải định dạng văn bản UTF-8 hoặc Plist."]
        )
    }

    static func saveEditableText(_ text: String, to url: URL) throws {
        let data = Data(text.utf8)
        if url.pathExtension.lowercased() == "plist" {
            // Kiểm tra cú pháp XML Plist hợp lệ trước khi ghi
            _ = try PropertyListSerialization.propertyList(from: data, options: [], format: nil)
        } else if url.pathExtension.lowercased() == "json" {
            // Kiểm tra cú pháp JSON hợp lệ trước khi ghi
            _ = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        }
        try data.write(to: url, options: .atomic)
    }

    private func sanitizeName(_ name: String) -> String {
        name
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "\\", with: "_")
            .replacingOccurrences(of: "..", with: "")
    }

    private func uniqueDestinationURL(for fileName: String) -> URL {
        let base = (fileName as NSString).deletingPathExtension
        let ext = (fileName as NSString).pathExtension
        var candidate = currentDirectoryURL.appendingPathComponent(fileName)
        var index = 1

        while fm.fileExists(atPath: candidate.path) {
            let numbered = ext.isEmpty ? "\(base) (\(index))" : "\(base) (\(index)).\(ext)"
            candidate = currentDirectoryURL.appendingPathComponent(numbered)
            index += 1
        }
        return candidate
    }
}
