#if os(macOS)
@preconcurrency import AppKit
import UniformTypeIdentifiers

// macOS: NSOpenPanel and NSSavePanel, run modally. The modal runs on the next
// turn of the main loop, so the call from Python returns first.

extension FilePicker {

    /// Shows an NSOpenPanel; `completion` receives the chosen files, or nil on Cancel.
    final class Presenter {

        private let allowedTypes: [String]
        private let multiple: Bool
        private let completion: ([URL]?) -> Void

        init(allowedTypes: [String], multiple: Bool, completion: @escaping ([URL]?) -> Void) {
            self.allowedTypes = allowedTypes
            self.multiple = multiple
            self.completion = completion
        }

        func present() {
            let panel = NSOpenPanel()
            panel.canChooseFiles = true
            panel.canChooseDirectories = false
            panel.allowsMultipleSelection = multiple
            panel.allowedContentTypes = allowedTypes.compactMap { UTType($0) }

            DispatchQueue.main.async {
                NSApp.activate(ignoringOtherApps: true)
                self.completion(panel.runModal() == .OK ? panel.urls : nil)
            }
        }
    }
}

extension SaveFile {

    /// Shows an NSSavePanel; `completion` receives the chosen location, or nil on Cancel.
    final class Presenter {

        private let title: String
        private let prompt: String
        private let nameFieldLabel: String
        private let allowedExtensions: [String]
        private let completion: (URL?) -> Void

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
        }

        func present() {
            let panel = NSSavePanel()
            panel.title = title
            panel.prompt = prompt
            panel.nameFieldLabel = nameFieldLabel
            if !allowedExtensions.isEmpty {
                panel.allowedContentTypes = allowedExtensions.compactMap {
                    UTType(filenameExtension: $0)
                }
            }

            DispatchQueue.main.async {
                NSApp.activate(ignoringOtherApps: true)
                self.completion(panel.runModal() == .OK ? panel.url : nil)
            }
        }
    }
}
#endif
