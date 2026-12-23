# py-filemanager

macOS open and save panels for Python. A small Swift module, written with
[PySwiftKit](https://github.com/Py-Swift/PySwiftKit), that shows `NSOpenPanel` and
`NSSavePanel` and hands the chosen path to a Python callback.

## Requirements

- macOS 13 or later
- Python 3.13 or later
- To build: Xcode with Swift 6.2 or later

## Usage

Call the panels from the main thread of a running AppKit application, for example a
Kivy or Toga app on macOS. The callback is called on the main thread too.

```python
from py_filemanager.py_filemanager import FilePicker, PySavePanel


def on_open(path: str) -> None:
    print("picked", path)


def on_save(path: str | None) -> None:
    print("save to", path)  # None when the panel was cancelled


# Open panel. The allowed types are uniform type identifiers.
picker = FilePicker()
picker.pick_file(["public.plain-text", "public.png"], False, on_open)

# Save panel. The allowed types are filename extensions.
panel = PySavePanel(
    title="Export",
    prompt="Save",
    name_field_label="Name:",
    allowed_extensions=["txt", "md"],
)
panel.show(on_save)
```

`pick_file(allowed_types, multiple, callback)` calls `callback` only when something was
chosen. With `multiple` false it passes the path as a `str`; with `multiple` true it
passes a `list[str]` with every selected path.

The four `PySavePanel` arguments are also properties that can be read and set before
`show(callback)`.

## Building

The wheel is built by [pyswiftkit-builder](https://github.com/Py-Swift/pyswiftkit-builder).
It is not on PyPI yet, so its wheel goes into `wheelhouse/` first:

```sh
pip wheel "git+https://github.com/Py-Swift/pyswiftkit-builder" --no-deps -w wheelhouse
pip wheel . --no-deps -w dist --find-links wheelhouse
pip install dist/py_filemanager-*.whl
```

The last command also installs [pyswiftkit](https://pypi.org/project/pyswiftkit/) from
PyPI. The module links against its `libPySwiftKit.dylib` at runtime; the library is not
copied into this wheel.

## License

MIT, see [LICENSE](LICENSE).
