import QuickLook
import SwiftUI
import UIKit

/// Wrapper QuickLook chuẩn iOS để xem trước ảnh, PDF, video, âm thanh, tài liệu trong Sandbox.
struct QuickLookPreviewSheet: UIViewControllerRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator {
        Coordinator(url: url)
    }

    func makeUIViewController(context: Context) -> UINavigationController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return UINavigationController(rootViewController: controller)
    }

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {
        context.coordinator.url = url
        if let ql = uiViewController.topViewController as? QLPreviewController {
            ql.reloadData()
        }
    }

    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        var url: URL

        init(url: URL) {
            self.url = url
        }

        func numberOfPreviewItems(in controller: QLPreviewController) -> Int {
            1
        }

        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            url as NSURL
        }
    }
}

/// Share Sheet chuẩn iOS (hỗ trợ cả 1 hoặc nhiều tệp, an toàn trên cả iPhone và iPad).
struct ActivityShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
        if let popover = vc.popoverPresentationController {
            popover.sourceView = UIView()
            popover.permittedArrowDirections = []
        }
        return vc
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

/// Trình mở menu "Mở bằng ứng dụng khác" (UIDocumentInteractionController) chuẩn Apple.
/// Cho phép người dùng chủ động gửi tệp từ Sandbox sang ứng dụng đích hỗ trợ định dạng tệp đó.
@MainActor
final class DocumentOpenInPresenter: NSObject, UIDocumentInteractionControllerDelegate {
    static let shared = DocumentOpenInPresenter()
    private var controller: UIDocumentInteractionController?

    /// Mở menu "Open In" (nếu không có app nhận riêng thì tự chuyển sang menu tùy chọn đầy đủ gồm Lưu vào Tệp / Chia sẻ).
    func presentOpenIn(for url: URL) -> Bool {
        guard let rootVC = topViewController(), let sourceView = rootVC.view else {
            return false
        }

        let docController = UIDocumentInteractionController(url: url)
        docController.delegate = self
        self.controller = docController

        let rect = CGRect(x: sourceView.bounds.midX, y: sourceView.bounds.midY, width: 1, height: 1)
        if docController.presentOpenInMenu(from: rect, in: sourceView, animated: true) {
            return true
        }
        return docController.presentOptionsMenu(from: rect, in: sourceView, animated: true)
    }

    func documentInteractionControllerViewControllerForPreview(_ controller: UIDocumentInteractionController) -> UIViewController {
        topViewController() ?? UIViewController()
    }

    private func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let keyWindow = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first
        var top = keyWindow?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}

/// Trình xem & chỉnh sửa trực tiếp cho tệp Text / JSON / Plist trong Sandbox.
struct TextFileEditorView: View {
    let fileURL: URL
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var content: String = ""
    @State private var errorMessage: String?
    @State private var savedBanner: Bool = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(Color.red.opacity(0.08))
                } else if savedBanner {
                    Text("Đã lưu thành công vào Sandbox.")
                        .font(.footnote)
                        .foregroundColor(.green)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(Color.green.opacity(0.10))
                }

                TextEditor(text: $content)
                    .font(.system(.footnote, design: .monospaced))
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.never)
                    .padding(8)
            }
            .navigationTitle(fileURL.lastPathComponent)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        do {
                            try SandboxFileManager.saveEditableText(content, to: fileURL)
                            errorMessage = nil
                            savedBanner = true
                            onSaved()
                        } catch {
                            savedBanner = false
                            errorMessage = "Lỗi lưu tệp: \(error.localizedDescription)"
                        }
                    }
                }
            }
            .onAppear {
                do {
                    content = try SandboxFileManager.loadEditableText(from: fileURL)
                    errorMessage = nil
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}
