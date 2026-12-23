import PySwiftKit
import PySerializing
import PySwiftWrapper
import UniformTypeIdentifiers
@preconcurrency import AppKit
@preconcurrency import CPython




@PyClass
final class FilePicker {

    @PyInit
    init() {
    }

    @PyMethod()
    func pick_file(allowedTypes: [String], multiple: Bool, callback: PyPointer) throws {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = multiple
        panel.allowedContentTypes = allowedTypes.compactMap({.init($0)})
        NSApp.activate(ignoringOtherApps: true)
        
        // The callback is held until the panel is closed and released there,
        // also when the panel is cancelled and the callback is never called.
        nonisolated(unsafe) let callback = callback.newRef

        // call modal async so we dont block the UI
        if multiple {
            // multiple selection: the callback receives a list with every chosen path
            nonisolated(unsafe) let py_callback = #PyCallable_V<[String]>(callback)
            DispatchQueue.main.async {
                if panel.runModal() == .OK {
                    py_callback(panel.urls.map { $0.path })
                }
                withAutoGIL { callback.decRef() }
            }
        } else {
            // single selection: the callback receives the path as a string
            nonisolated(unsafe) let py_callback = #PyCallable_V<String?>(callback)
            DispatchQueue.main.async {
                if panel.runModal() == .OK {
                    py_callback(panel.url?.path)
                }
                withAutoGIL { callback.decRef() }
            }
        }
    }
}

// ---------------------------------------------------------------------------
// PySavePanel — NSSavePanel for choosing a save location
// ---------------------------------------------------------------------------

@PyClass
final class PySavePanel: @unchecked Sendable {

    @PyProperty var title: String
    @PyProperty var prompt: String
    @PyProperty var name_field_label: String
    @PyProperty var allowed_extensions: [String]

    @PyInit
    init(title: String, prompt: String, name_field_label: String, allowed_extensions: [String]) {
        self.title = title
        self.prompt = prompt
        self.name_field_label = name_field_label
        self.allowed_extensions = allowed_extensions
    }

    /// Shows the panel; callback receives the chosen path or nil on Cancel.
    @PyMethod()
    func show(callback: PyPointer) {
        nonisolated(unsafe) let py_callback = #PyCallable_V<String?>(callback, once: true)
        let t = title
        let pr = prompt
        let label = name_field_label
        let exts = allowed_extensions
        DispatchQueue.main.async {
            let panel = NSSavePanel()
            panel.title = t
            panel.prompt = pr
            panel.nameFieldLabel = label
            if !exts.isEmpty {
                panel.allowedContentTypes = exts.compactMap {
                    UTType(filenameExtension: $0)
                }
            }
            NSApp.activate(ignoringOtherApps: true)
            guard panel.runModal() == .OK else {
                py_callback(nil)
                return
            }
            py_callback(panel.url?.path)
        }
    }
}

// ---------------------------------------------------------------------------
// Module definition — the struct is named exactly like the .dynamic product
// ("py_filemanager"): in pip mode @PyModule generates the Python entry point
// PyInit_<struct name>, which `import py_filemanager` looks up.
// ---------------------------------------------------------------------------

@PyModule
struct py_filemanager: PyModuleProtocol {

    static let py_classes: [any (PyClassProtocol & AnyObject).Type] = [
        FilePicker.self,
        PySavePanel.self,
    ]
}
