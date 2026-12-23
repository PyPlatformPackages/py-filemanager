
import PySwiftKit
import PySerializing
import PySwiftWrapper



@PyClass
final class Greeter {

    @PyProperty var name: String

    @PyInit
    init(name: String) {
        self.name = name
    }

    @PyMethod()
    func greet() -> String {
        "Hello from Swift, \(name)!"
    }

    @PyMethod()
    func add(a: Int, b: Int) -> Int {
        a + b
    }
}


@PyModule(name: "greeter")
struct GreeterModule: PyModuleProtocol {

    static var py_classes: [any (PyClassProtocol & AnyObject).Type] = [
        Greeter.self
    ]
}


// ---------------------------------------------------------------------------
// Python entry point — @_cdecl exports the C symbol PyInit_greeter which
// Python's import machinery calls when `import greeter` is executed.
// ---------------------------------------------------------------------------

@_cdecl("PyInit_greeter")
public func PyInit_greeter() -> PyPointer? {
    GreeterModule.py_init()
}
