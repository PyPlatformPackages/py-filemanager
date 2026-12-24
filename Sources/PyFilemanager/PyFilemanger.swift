import Foundation
import PySwiftKit
import PySerializing
import PySwiftWrapper
@preconcurrency import CPython

// The Python classes are shared by macOS and iOS. Each one shows the platform's
// own picker through its nested `Presenter`, which is written once per platform:
// PyFilemanager+macOS.swift and PyFilemanager+iOS.swift.

// ---------------------------------------------------------------------------
// FilePicker — choose one or more existing files
// ---------------------------------------------------------------------------

@MainActor
@PyClass
final class FilePicker {
    
    @PyInit
    init() {
    }
    
    @PyMethod()
    func pick_file(allowedTypes: [String], multiple: Bool, callback: PyPointer) throws {
        // The callback is held until the picker is closed and released there,
        // also when the picker is cancelled and the callback is never called.
        let callback = callback.newRef
        
        // With multiple the callback receives a list with every chosen path,
        // otherwise the path as a string.
        let deliver: ([URL]) -> Void
        if multiple {
            let py_callback = #PyCallable_V<[String]>(callback)
            deliver = { urls in py_callback(urls.map(\.path)) }
        } else {
            let py_callback = #PyCallable_V<String?>(callback)
            deliver = { urls in py_callback(urls.first?.path) }
        }
        
        Presenter(allowedTypes: allowedTypes, multiple: multiple) { urls in
            if let urls { deliver(urls) }
            withAutoGIL { callback.decRef() }
        }.present()
    }
}

// ---------------------------------------------------------------------------
// SaveFile — choose a save location
// ---------------------------------------------------------------------------

@MainActor
@PyClass
final class SaveFile {
    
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
        let py_callback = #PyCallable_V<String?>(callback, once: true)
        Presenter(
            title: title,
            prompt: prompt,
            nameFieldLabel: name_field_label,
            allowedExtensions: allowed_extensions
        ) { url in
            py_callback(url?.path)
        }.present()
    }
}

@MainActor
@PyClass
final class FilePath {
    
    static let fm = FileManager()
    
    @PyMethod
    static func document() -> URL? {
#if os(iOS)
        if #available(iOS 16, *) {
            .documentsDirectory
        } else {
            nil
        }
#else
            .documentsDirectory
#endif
    }
    
    @PyMethod
    static func downloads() -> URL? {
        #if os(iOS)
        if #available(iOS 16, *) {
            .downloadsDirectory
        } else {
            nil
        }
        #else
        .downloadsDirectory
        #endif
    }
    
    @PyMethod
    static func desktop() -> URL? {
        #if os(iOS)
        if #available(iOS 16, *) {
            .desktopDirectory
        } else {
            nil
        }
        #else
            .desktopDirectory
        #endif
    }
    
    @PyMethod
    static func home() -> URL? {
        #if os(iOS)
        if #available(iOS 16, *) {
            .homeDirectory
        } else {
            nil
        }
        #else
            .homeDirectory
        #endif
    }
}

// ---------------------------------------------------------------------------
// Module definition — the struct is named exactly like the .dynamic product
// ("py_filemanager"): in pip mode @PyModule generates the Python entry point
// PyInit_<struct name>, which `import py_filemanager` looks up.
//
// @MainActor is written out because the macro cannot see the target's default
// isolation, and @preconcurrency lets the main-actor struct conform.
// ---------------------------------------------------------------------------

@MainActor
@PyModule
struct py_filemanager: @preconcurrency PyModuleProtocol {
    
    static let py_classes: [any (PyClassProtocol & AnyObject).Type] = [
        FilePicker.self,
        SaveFile.self,
        FilePath.self
    ]
}
