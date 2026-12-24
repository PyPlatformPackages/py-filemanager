#if os(iOS)
@preconcurrency import UIKit
import UniformTypeIdentifiers

// iOS: UIDocumentPickerViewController, presented over the app's top view
// controller. The pickers need iOS 14; on iOS 13 they report Cancel.

extension FilePicker {

    /// Shows a document picker; `completion` receives the chosen files, or nil on Cancel.
    /// The files are copies the picker makes inside the app, so Python can read them.
    final class Presenter: NSObject, UIDocumentPickerDelegate {

        private let allowedTypes: [String]
        private let multiple: Bool
        private let completion: ([URL]?) -> Void
        /// The picker holds its delegate weakly, so the presenter keeps itself until the picker closes.
        private var keepAlive: Presenter?

        init(allowedTypes: [String], multiple: Bool, completion: @escaping ([URL]?) -> Void) {
            self.allowedTypes = allowedTypes
            self.multiple = multiple
            self.completion = completion
            super.init()
        }

        func present() {
            guard #available(iOS 14.0, *), let host = topViewController() else {
                completion(nil)
                return
            }
            let types = allowedTypes.compactMap { UTType($0) }
            let picker = UIDocumentPickerViewController(
                forOpeningContentTypes: types.isEmpty ? [.item] : types,
                asCopy: true
            )
            picker.allowsMultipleSelection = multiple
            picker.delegate = self
            keepAlive = self
            host.present(picker, animated: true)
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            finish(urls)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            finish(nil)
        }

        private func finish(_ urls: [URL]?) {
            completion(urls)
            keepAlive = nil
        }
    }
}

extension SaveFile {

    /// iOS has no save panel: an alert asks for the file name, then a document
    /// picker for the folder to save in. `completion` receives the file's location
    /// in that folder, or nil on Cancel. The file is not created: Python writes it.
    ///
    /// title is the alert's title, name_field_label the name field's placeholder
    /// and prompt the confirm button. As NSSavePanel does, the first allowed
    /// extension is added to a name that has none of them.
    final class Presenter: NSObject, UIDocumentPickerDelegate {

        private let title: String
        private let prompt: String
        private let nameFieldLabel: String
        private let allowedExtensions: [String]
        private let completion: (URL?) -> Void
        private var fileName = ""
        /// The picker holds its delegate weakly, so the presenter keeps itself until it is done.
        private var keepAlive: Presenter?

        init(
            title: String,
            prompt: String,
            nameFieldLabel: String,
            allowedExtensions: [String],
            completion: @escaping (URL?) -> Void
        ) {
            self.title = title
            self.prompt = prompt
            self.nameFieldLabel = nameFieldLabel
            self.allowedExtensions = allowedExtensions
            self.completion = completion
            super.init()
        }

        func present() {
            guard let host = topViewController() else {
                completion(nil)
                return
            }
            keepAlive = self

            let alert = UIAlertController(
                title: title.isEmpty ? nil : title,
                message: nil,
                preferredStyle: .alert
            )
            let placeholder = nameFieldLabel
            alert.addTextField { $0.placeholder = placeholder }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in
                self.finish(nil)
            })
            alert.addAction(UIAlertAction(title: prompt.isEmpty ? "Save" : prompt, style: .default) { [weak alert] _ in
                self.fileName = alert?.textFields?.first?.text ?? ""
                self.chooseFolder()
            })
            host.present(alert, animated: true)
        }

        private func chooseFolder() {
            guard #available(iOS 14.0, *), let host = topViewController() else {
                finish(nil)
                return
            }
            let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
            picker.delegate = self
            host.present(picker, animated: true)
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let folder = urls.first else {
                finish(nil)
                return
            }
            // Python writes the file after this returns, so access to the folder
            // is left open for the rest of the app's run.
            _ = folder.startAccessingSecurityScopedResource()
            finish(folder.appendingPathComponent(savedName()))
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            finish(nil)
        }

        /// The typed name, "Untitled" when empty, with the first allowed extension
        /// added when it has none of them.
        private func savedName() -> String {
            let typed = fileName.trimmingCharacters(in: .whitespacesAndNewlines)
            let name = typed.isEmpty ? "Untitled" : typed
            let ext = (name as NSString).pathExtension.lowercased()
            guard let first = allowedExtensions.first,
                  !allowedExtensions.contains(where: { $0.lowercased() == ext })
            else { return name }
            return "\(name).\(first)"
        }

        private func finish(_ url: URL?) {
            completion(url)
            keepAlive = nil
        }
    }
}

/// The view controller to present from: the top of the key window's stack.
private func topViewController() -> UIViewController? {
    let windows = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap(\.windows)
    var top = (windows.first(where: \.isKeyWindow) ?? windows.first)?.rootViewController
    while let presented = top?.presentedViewController {
        top = presented
    }
    return top
}
#endif
