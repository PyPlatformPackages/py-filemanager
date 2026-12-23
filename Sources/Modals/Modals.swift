import PySwiftKit
import PySerializing
import PySwiftWrapper
@preconcurrency import AppKit
import UniformTypeIdentifiers


// ---------------------------------------------------------------------------
// PyAlert — NSAlert popup with OK / Cancel
// ---------------------------------------------------------------------------

@PyClass
final class PyAlert {

    @PyProperty var title: String
    @PyProperty var message: String

    @PyInit
    init(title: String, message: String) {
        self.title = title
        self.message = message
    }

    /// Shows the alert; callback receives "-OK-" or "-Cancel-".
    @PyMethod()
    func show(callback: PyPointer) {
        let py_callback = #PyCallable_V<String>(callback, once: true)
        let t = title
        let m = message
        let alert = NSAlert()
        alert.messageText = t
        alert.informativeText = m
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.async {
            let response = alert.runModal()
            py_callback(response == .alertFirstButtonReturn ? "-OK-" : "-Cancel-")
        }
    }
}


// ---------------------------------------------------------------------------
// PyInput — NSAlert with an embedded NSTextField for text input
// ---------------------------------------------------------------------------

@PyClass
final class PyInput {

    @PyProperty var title: String
    @PyProperty var message: String
    @PyProperty var placeholder: String

    @PyInit
    init(title: String, message: String, placeholder: String) {
        self.title = title
        self.message = message
        self.placeholder = placeholder
    }

    /// Shows the dialog; callback receives the entered string or nil on Cancel.
    @PyMethod()
    func show(callback: PyPointer) {
        let py_callback = #PyCallable_V<String?>(callback, once: true)
        let t = title
        let m = message
        let ph = placeholder
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = t
            alert.informativeText = m
            alert.addButton(withTitle: "OK")
            alert.addButton(withTitle: "Cancel")

            let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
            field.placeholderString = ph
            alert.accessoryView = field
            alert.window.initialFirstResponder = field

            NSApp.activate(ignoringOtherApps: true)
            let response = alert.runModal()
            py_callback(response == .alertFirstButtonReturn ? field.stringValue : nil)
        }
    }
}





// ---------------------------------------------------------------------------
// PyColorPanel — NSColorPanel picker; callback receives hex string "#RRGGBB"
// ---------------------------------------------------------------------------

@PyClass
final class PyColorPanel {

    @PyInit
    init() {}

    @PyMethod()
    func show(start_color: [Double], callback: PyPointer) {

        let py_callback = #PyCallable_V<String?>(callback, once: true)

        DispatchQueue.main.async {
            let panel = NSColorPanel.shared
            panel.setTarget(nil)
            panel.setAction(nil)
            panel.isContinuous = false
            NSApp.activate(ignoringOtherApps: true)

            // Use a one-shot observation via a small helper window modal session.
            let alert = NSAlert()
            alert.messageText = "Choose a colour"
            alert.addButton(withTitle: "Select")
            alert.addButton(withTitle: "Cancel")
            let cwell = NSColorWell(frame: NSRect(x: 0, y: 0, width: 180, height: 80))
            cwell.color = .init(cgColor:  CGColor(srgbRed: start_color[0], green: start_color[1], blue: start_color[2], alpha: start_color[3]))!
            alert.accessoryView = cwell
            cwell.activate(true)

            if alert.runModal() == .alertFirstButtonReturn,
               let well = alert.accessoryView as? NSColorWell,
               let color = well.color.usingColorSpace(.sRGB) {
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                color.getRed(&r, green: &g, blue: &b, alpha: &a)
                let hex = String(
                    format: "#%02X%02X%02X",
                    Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded())
                )
                cwell.deactivate()
                
                py_callback(hex)
                
            } else {
                py_callback(nil)
            }
        }
    }
}


// ---------------------------------------------------------------------------
// Module
// ---------------------------------------------------------------------------

@PyModule(name: "modals")
struct ModalsModule: PyModuleProtocol {

    static var py_classes: [any (PyClassProtocol & AnyObject).Type] = [
        PyAlert.self,
        PyInput.self,
        PyColorPanel.self,
    ]

}

@_cdecl("PyInit_modals")
public func PyInit_modals() -> PyPointer? {
    ModalsModule.py_init()
}

