# py-filemanager

Open and save panels for Python on macOS and iOS. A small Swift module, written with
[PySwiftKit](https://github.com/Py-Swift/PySwiftKit), that shows the platform's own file
pickers and hands the chosen path to a Python callback: `NSOpenPanel` and `NSSavePanel`
on macOS, `UIDocumentPickerViewController` on iOS. It also gives the paths of the usual
user folders.

## Requirements

- macOS 13 or later, or iOS 14 or later. On iOS 13 the module loads, but the pickers
  act as if they were cancelled.
- Python 3.13 or later
- To build: Xcode with Swift 6.2 or later

## Usage

Call the classes from the main thread of a running app, for example a Kivy or Toga
app. The callback is called on the main thread too.

```python
from py_filemanager.py_filemanager import FilePath, FilePicker, SaveFile


def on_open(path: str) -> None:
    print("picked", path)


def on_save(path: str | None) -> None:
    print("save to", path)  # None when the panel was cancelled


# Open panel. The allowed types are uniform type identifiers.
picker = FilePicker()
picker.pick_file(["public.plain-text", "public.png"], False, on_open)

# Save panel. The allowed types are filename extensions.
panel = SaveFile(
    title="Export",
    prompt="Save",
    name_field_label="Name:",
    allowed_extensions=["txt", "md"],
)
panel.show(on_save)

# User folders.
print(FilePath.document())  # for example /Users/me/Documents
```

`pick_file(allowed_types, multiple, callback)` calls `callback` only when something was
chosen. With `multiple` false it passes the path as a `str`; with `multiple` true it
passes a `list[str]` with every selected path.

`show(callback)` calls `callback` once, with the chosen path or with `None` on Cancel.
It does not create the file. The four `SaveFile` arguments are also properties that can
be read and set before `show`.

`FilePath.document()`, `downloads()`, `desktop()` and `home()` return the folder's path
as a `str`. On iOS the paths are inside the app's own container, and they are `None`
before iOS 16.

### On iOS

The pickers are shown over the app's top view controller.

- `pick_file` opens the document picker. The callback receives copies of the chosen
  files that the picker places inside the app, so Python can read them.
- iOS has no save panel, so `show` takes two steps. An alert asks for the file name:
  `title` is its title, `name_field_label` the placeholder of the name field and
  `prompt` its confirm button. Then a document picker asks for the folder, and the
  callback receives the path of the file in that folder. An empty name becomes
  `Untitled`, and as on macOS the first allowed extension is added to a name that has
  none of them. The app can write in the chosen folder until it quits.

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
