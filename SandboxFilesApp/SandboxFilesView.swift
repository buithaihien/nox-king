import SwiftUI
import UniformTypeIdentifiers

struct SandboxFilesView: View {
    @StateObject private var manager: SandboxFileManager
    let isRoot: Bool

    @State private var showImporter = false
    @State private var showExporter = false
    @State private var exportDoc: ExportedSandboxDocument?
    @State private var exportFileName = "exported_file"

    @State private var isSelecting = false
    @State private var selectedIDs: Set<URL> = []

    @State private var activeSheet: ActiveSheet?
    @State private var inputText = ""

    enum ActiveSheet: Identifiable {
        case newFolder
        case newTextFile
        case rename(SandboxFileItem)
        case downloadURL
        case quickLook(URL)
        case textEditor(URL)
        case share([URL])

        var id: String {
            switch self {
            case .newFolder: return "newFolder"
            case .newTextFile: return "newTextFile"
            case .rename(let item): return "rename_\(item.url.path)"
            case .downloadURL: return "downloadURL"
            case .quickLook(let url): return "quickLook_\(url.path)"
            case .textEditor(let url): return "textEditor_\(url.path)"
            case .share(let urls): return "share_\(urls.map(\.path).joined(separator: "|"))"
            }
        }
    }

    init(directoryURL: URL, isRoot: Bool = false) {
        _manager = StateObject(wrappedValue: SandboxFileManager(directoryURL: directoryURL))
        self.isRoot = isRoot
    }

    var body: some View {
        VStack(spacing: 0) {
            List {
                if let errorMessage = manager.errorMessage {
                    Section {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text(errorMessage)
                                .font(.footnote)
                                .foregroundColor(.red)
                        }
                    }
                } else if let statusMessage = manager.statusMessage {
                    Section {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text(statusMessage)
                                .font(.footnote)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Section(
                    header: Text(manager.relativePathDisplay),
                    footer: Text("Bấm nút chia sẻ trên mỗi tệp để mở trực tiếp bằng ứng dụng khác hoặc lưu ra Tệp (Files).")
                ) {
                    if manager.filteredItems.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(manager.searchText.isEmpty ? "Thư mục trống" : "Không tìm thấy kết quả")
                                .font(.headline)
                            Text("Nhấn nút + ở góc trên để nhập tệp từ Files hoặc tải tệp từ HTTPS vào Sandbox.")
                                .font(.footnote)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 6)
                    } else {
                        ForEach(manager.filteredItems) { item in
                            row(for: item)
                        }
                        .onDelete { offsets in
                            let current = manager.filteredItems
                            for index in offsets {
                                manager.delete(current[index])
                            }
                        }
                    }
                }
            }

            if isSelecting {
                multiSelectBar
            }
        }
        .overlay {
            if manager.isWorking {
                ZStack {
                    Color.black.opacity(0.25).ignoresSafeArea()
                    ProgressView("Đang xử lý...")
                        .padding(20)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                }
            }
        }
        .navigationTitle(isRoot ? "NOX KING" : manager.currentDirectoryURL.lastPathComponent)
        .searchable(text: $manager.searchText, prompt: "Tìm tên tệp hoặc thư mục")
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button(isSelecting ? "Xong" : "Chọn") {
                    isSelecting.toggle()
                    if !isSelecting {
                        selectedIDs.removeAll()
                    }
                }

                if !isSelecting {
                    Menu {
                        Picker("Sắp xếp theo", selection: $manager.sortOption) {
                            ForEach(SandboxSortOption.allCases) { option in
                                Text(option.rawValue).tag(option)
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }

                    Menu {
                        Button {
                            showImporter = true
                        } label: {
                            Label("Nhập tệp từ Files", systemImage: "square.and.arrow.down")
                        }

                        Button {
                            inputText = ""
                            activeSheet = .downloadURL
                        } label: {
                            Label("Tải tệp từ URL HTTPS", systemImage: "icloud.and.arrow.down")
                        }

                        Divider()

                        Button {
                            inputText = ""
                            activeSheet = .newFolder
                        } label: {
                            Label("Tạo thư mục mới", systemImage: "folder.badge.plus")
                        }

                        Button {
                            inputText = "note.txt"
                            activeSheet = .newTextFile
                        } label: {
                            Label("Tạo tệp văn bản", systemImage: "doc.badge.plus")
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
        }
        .onAppear {
            manager.reload()
        }
        .onReceive(NotificationCenter.default.publisher(for: .sandboxFilesDidImportExternal)) { _ in
            manager.reload()
        }
        .refreshable {
            manager.reload()
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.item],
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case .success(let urls):
                manager.importFiles(from: urls)
            case .failure(let error):
                manager.errorMessage = "Không thể mở trình chọn tệp: \(error.localizedDescription)"
            }
        }
        .fileExporter(
            isPresented: $showExporter,
            document: exportDoc,
            contentType: .data,
            defaultFilename: exportFileName
        ) { result in
            switch result {
            case .success:
                manager.statusMessage = "Đã xuất tệp \"\(exportFileName)\" ra ứng dụng Tệp (Files)."
            case .failure(let error):
                manager.errorMessage = "Lỗi khi xuất tệp: \(error.localizedDescription)"
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .newFolder:
                SingleInputSheet(
                    title: "Tạo thư mục mới",
                    placeholder: "Ví dụ: TaiLieu",
                    confirmTitle: "Tạo",
                    text: $inputText
                ) { value in
                    manager.createFolder(named: value)
                }

            case .newTextFile:
                SingleInputSheet(
                    title: "Tạo tệp văn bản",
                    placeholder: "Ví dụ: config.json hoặc note.txt",
                    confirmTitle: "Tạo",
                    text: $inputText
                ) { value in
                    manager.createTextFile(named: value)
                }

            case .rename(let item):
                SingleInputSheet(
                    title: "Đổi tên",
                    placeholder: item.name,
                    confirmTitle: "Lưu",
                    text: $inputText
                ) { value in
                    manager.rename(item, to: value)
                }

            case .downloadURL:
                SingleInputSheet(
                    title: "Tải tệp từ HTTPS",
                    placeholder: "https://example.com/file.json",
                    confirmTitle: "Tải về",
                    text: $inputText,
                    keyboardType: .URL
                ) { value in
                    Task {
                        await manager.downloadFile(from: value)
                    }
                }

            case .quickLook(let url):
                QuickLookPreviewSheet(url: url)

            case .textEditor(let url):
                TextFileEditorView(fileURL: url) {
                    manager.reload()
                }

            case .share(let urls):
                ActivityShareSheet(activityItems: urls)
            }
        }
    }

    private var selectedFileURLs: [URL] {
        manager.filteredItems
            .filter { !$0.isDirectory && selectedIDs.contains($0.id) }
            .map(\.url)
    }

    private var multiSelectBar: some View {
        HStack(spacing: 12) {
            Button {
                let urls = selectedFileURLs
                if urls.isEmpty {
                    manager.errorMessage = "Hãy chọn ít nhất 1 tệp (không chọn thư mục) để chia sẻ."
                } else {
                    activeSheet = .share(urls)
                }
            } label: {
                Label("Chia sẻ / Mở bằng app khác (\(selectedFileURLs.count))", systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(selectedFileURLs.isEmpty)

            Button(role: .destructive) {
                let targets = manager.filteredItems.filter { selectedIDs.contains($0.id) }
                for item in targets {
                    manager.delete(item)
                }
                selectedIDs.removeAll()
                isSelecting = false
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.bordered)
            .disabled(selectedIDs.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }

    @ViewBuilder
    private func row(for item: SandboxFileItem) -> some View {
        if isSelecting {
            Button {
                if selectedIDs.contains(item.id) {
                    selectedIDs.remove(item.id)
                } else {
                    selectedIDs.insert(item.id)
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: selectedIDs.contains(item.id) ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(selectedIDs.contains(item.id) ? .accentColor : .secondary)
                    itemLabel(item)
                }
            }
            .foregroundColor(.primary)
        } else if item.isDirectory {
            NavigationLink(destination: SandboxFilesView(directoryURL: item.url, isRoot: false)) {
                itemLabel(item)
            }
            .contextMenu { itemContextMenu(for: item) }
        } else {
            HStack(spacing: 10) {
                Button {
                    if item.isTextEditable {
                        activeSheet = .textEditor(item.url)
                    } else {
                        activeSheet = .quickLook(item.url)
                    }
                } label: {
                    itemLabel(item)
                }
                .foregroundColor(.primary)

                Spacer(minLength: 4)

                Menu {
                    Button {
                        if !DocumentOpenInPresenter.shared.presentOpenIn(for: item.url) {
                            activeSheet = .share([item.url])
                        }
                    } label: {
                        Label("Mở bằng ứng dụng khác", systemImage: "arrow.up.forward.app")
                    }

                    Button {
                        activeSheet = .share([item.url])
                    } label: {
                        Label("Share Sheet (Chia sẻ)", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        if let doc = manager.prepareExportDocument(for: item) {
                            exportDoc = doc
                            exportFileName = item.name
                            showExporter = true
                        }
                    } label: {
                        Label("Lưu ra ứng dụng Tệp (Files)", systemImage: "folder")
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up.circle.fill")
                        .font(.title3)
                        .foregroundColor(.accentColor)
                }
                .buttonStyle(.borderless)
            }
            .contextMenu { itemContextMenu(for: item) }
        }
    }

    private func itemLabel(_ item: SandboxFileItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: iconName(for: item))
                .font(.title3)
                .foregroundColor(item.isDirectory ? .blue : .accentColor)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.name)
                    .font(.body)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    if !item.isDirectory {
                        Text(ByteCountFormatter.string(fromByteCount: item.size, countStyle: .file))
                    } else {
                        Text("Thư mục")
                    }
                    if let modified = item.modifiedAt {
                        Text("•")
                        Text(modified, style: .date)
                    }
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private func itemContextMenu(for item: SandboxFileItem) -> some View {
        if !item.isDirectory {
            Button {
                if !DocumentOpenInPresenter.shared.presentOpenIn(for: item.url) {
                    activeSheet = .share([item.url])
                }
            } label: {
                Label("Mở bằng ứng dụng khác", systemImage: "arrow.up.forward.app")
            }

            Button {
                activeSheet = .share([item.url])
            } label: {
                Label("Chia sẻ (Share Sheet)", systemImage: "paperplane")
            }

            Button {
                if let doc = manager.prepareExportDocument(for: item) {
                    exportDoc = doc
                    exportFileName = item.name
                    showExporter = true
                }
            } label: {
                Label("Lưu ra Tệp (Files)", systemImage: "square.and.arrow.up")
            }

            Divider()

            Button {
                activeSheet = .quickLook(item.url)
            } label: {
                Label("Xem trước (QuickLook)", systemImage: "eye")
            }

            if item.isTextEditable {
                Button {
                    activeSheet = .textEditor(item.url)
                } label: {
                    Label("Sửa nội dung", systemImage: "pencil")
                }
            }
        }

        Button {
            manager.compressToZip(item)
        } label: {
            Label("Nén thành ZIP", systemImage: "archivebox")
        }

        Button {
            inputText = item.name
            activeSheet = .rename(item)
        } label: {
            Label("Đổi tên", systemImage: "character.cursor.ibeam")
        }

        Button {
            manager.duplicate(item)
        } label: {
            Label("Nhân bản", systemImage: "plus.square.on.square")
        }

        Divider()

        Button(role: .destructive) {
            manager.delete(item)
        } label: {
            Label("Xóa", systemImage: "trash")
        }
    }

    private func iconName(for item: SandboxFileItem) -> String {
        if item.isDirectory { return "folder.fill" }
        switch item.fileExtension {
        case "zip", "gz", "tar": return "doc.zipper"
        case "png", "jpg", "jpeg", "heic", "gif", "webp": return "photo.fill"
        case "pdf": return "doc.richtext.fill"
        case "json", "plist", "xml", "yaml", "yml": return "curlybraces"
        case "txt", "md", "log": return "doc.text.fill"
        case "mp3", "m4a", "wav": return "waveform"
        case "mp4", "mov": return "film.fill"
        default: return "doc.fill"
        }
    }
}

private struct SingleInputSheet: View {
    let title: String
    let placeholder: String
    let confirmTitle: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    let onConfirm: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboardType)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(confirmTitle) {
                        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
                        dismiss()
                        if !value.isEmpty {
                            onConfirm(value)
                        }
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
