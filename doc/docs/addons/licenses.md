---
description: "Manage license and copyright for third party graphics, software or libraries."
---

# License Manager

Download: [**Godot Asset Store**](https://store.godotengine.org/asset/kenyoni/license-manager) | [**GitHub**](https://github.com/kenyoni-software/godot-addons/releases)

Manage license and copyright for third party graphics, software or libraries.
Group them into categories, add descriptions or web links.

You will find the License Manager in the bottom dock in the main screen. If the License Manager was closed open it with `Editor -> Editor Docks -> Licenses` or use the editor command `Show License Manager`.

The License Manager provides:

- A sidebar with categories, a text filter and collapsible component groups.
- Tabs for a component's metadata, resource paths and copyrights and licenses.
- Adding components manually, generating or updating them from an addon's `plugin.cfg`, or generating them from engine components.
- A new File System context menu to show the license of a file or folder.
- Drag and drop support for resource paths and license files.
- Suggestions for license files named `LICENSE`, `LICENSE.md` or `LICENSE.txt` found in a component's resource directories, plus common licenses.
- Warnings and errors for incomplete components, invalid web links, and missing paths or license files.
- Duplicating and removing components and renaming categories inline.

The data is stored inside a json file. This file is automatically added to the export, you do not need to add it yourself. If you provide license files instead of a text, they are also exported.

If paths are added to license data, they will be automatically adjusted if you rename or move a file or folder inside the editor. This also applies to license files and the license catalog itself.

You can change the project license file either with the catalog menu at the upper right. Or modify this and the indentation of the license file at the project settings under the menu `Addons` -> `Licenses`.

To change the indentation of the license file, use `Indentation` in the catalog menu or set it in the project setting under `Addons -> Licenses -> Indentation`. The default is `Spaces` (4 spaces). You can also set it to `None` or `Tabs`.

## Compatibility

| Godot | Version        |
| ----- | -------------- |
| 4.8   | >= 1.12.0      |
| 4.7   | 1.9.0 - 1.11.2 |
| 4.6   | 1.9.0 - 1.12.0 |
| 4.5   | 1.9.0 - 1.12.0 |
| 4.4   | 1.9.0 - 1.10.0 |
| 4.3   | 1.8.0 - 1.8.3  |
| 4.2   | 1.6.0 - 1.7.8  |
| 4.1   | <= 1.5.0       |

## Screenshot

![license manager screenshot](licenses/license_manager.png "License Manager")

## Example

{{ kny:source "/examples/licenses/" }}

## Interface

### Licenses

{{ kny:source "/addons/licenses/licenses.gd" "res://addons/licenses/licenses.gd" }}

Providing static utility and static functions to save and load licenses.

#### Methods

{{ kny:godot bool }} compare_components_ascending(lhs: [Component](#component), rhs: [Component](#component)) static {: .kny-mono-font }
:     Compare components ascending.

[Component](#component) get_engine_component(name: {{ kny:godot String }}) static {: .kny-mono-font }
:     Get engine component by name.

{{ kny:godot Array }}[[Component](#component)] get_engine_components() static {: .kny-mono-font }
:     Get all engine components.

{{ kny:godot Array }}[[Component](#component)] get_required_engine_components() static {: .kny-mono-font }
:     DEPRECATED: Use `get_engine_components` instead.
:     Get engine components which are marked as required to mention.

{{ kny:godot Error }} save(components: {{ kny:godot Array }}[[Component](#component)], file_path: {{ kny:godot String }}, indent: {{ kny:godot String }}="") -> static {: .kny-mono-font }
:     Save array of components to file.

[LoadResult](#licensesloadresult) load(file_path: {{ kny:godot String }}) static {: .kny-mono-font }
:     Load licenses from file.

{{ kny:godot Error }} set_license_data_filepath(path: {{ kny:godot String }}) static {: .kny-mono-font }
:     Set the project license data path and save the project settings.

{{ kny:godot String }} get_license_data_filepath() static {: .kny-mono-font }
:     Returns the project license data path.

### Licenses.LoadResult

{{ kny:badge extends RefCounted --left-bg }}

{{ kny:source "/addons/licenses/licenses.gd" "res://addons/licenses/licenses.gd" }}

Loading result returned when loading a licenses file.

#### Properties

| Name                           | Type                                                               | Description                        |
| ------------------------------ | ------------------------------------------------------------------ | ---------------------------------- |
| components {: .kny-mono-font } | {{ kny:godot Array }}[[Component](#component)] {: .kny-mono-font } | Components.                        |
| err_msg {: .kny-mono-font }    | {{ kny:godot String }}                                             | Error message when loading failed. |

### Component

{{ kny:badge extends RefCounted --left-bg }}

{{ kny:source "/addons/licenses/component.gd" "res://addons/licenses/component.gd" }}

Component class, data wrapper for all information regarding one license item.

#### Properties

| Name                            | Type                                                                    | Description                                                                |
| ------------------------------- | ----------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| category {: .kny-mono-font }    | {{ kny:godot String }}                                                  | Use to structure the licenses to top categories. E.g. Textures, Fonts, ... |
| contact {: .kny-mono-font }     | {{ kny:godot String }}                                                  | Contact of developer.                                                      |
| copyright {: .kny-mono-font }   | {{ kny:godot PackedStringArray }}                                       | Copyrights.                                                                |
| description {: .kny-mono-font } | {{ kny:godot String }}                                                  | Additional description.                                                    |
| id {: .kny-mono-font }          | {{ kny:godot String }}                                                  | Identifier.                                                                |
| licenses {: .kny-mono-font }    | {{ kny:godot Array }}[[License](#componentlicense)] {: .kny-mono-font } | Licenses.                                                                  |
| name {: .kny-mono-font }        | {{ kny:godot String }}                                                  | Name of the software or component.                                         |
| paths {: .kny-mono-font }       | {{ kny:godot PackedStringArray }}                                       | Path to affected files or directories.                                     |
| readonly {: .kny-mono-font }    | {{ kny:godot bool }}                                                    | If `true`, the component is read-only. This flag is not serialized.        |
| version {: .kny-mono-font }     | {{ kny:godot String }}                                                  | Version of the software or component.                                      |
| web {: .kny-mono-font }         | {{ kny:godot String }}                                                  | Web url to project page.                                                   |

#### Methods

{{ kny:godot PackedStringArray }} get_warnings() const {: .kny-mono-font }
:     Get warnings regarding this component, e.g. missing identifier, name, license, copyright or paths.

{{ kny:godot Dictionary }} serialize() const {: .kny-mono-font }
:     Serialize to dictionary.

[Component](#component) deserialize(data: {{ kny:godot Dictionary }}) {: .kny-mono-font }
:     Load values from dictionary.

[Component](#component) duplicate() const {: .kny-mono-font }
:     Returns a duplicate of itself.

### Component.License

{{ kny:badge extends RefCounted --left-bg }}

{{ kny:source "/addons/licenses/component.gd" "res://addons/licenses/component.gd" }}

License class.

#### Properties

| Name                           | Type                   | Description                                                                               |
| ------------------------------ | ---------------------- | ----------------------------------------------------------------------------------------- |
| name {: .kny-mono-font }       | {{ kny:godot String }} | Full name.                                                                                |
| identifier {: .kny-mono-font } | {{ kny:godot String }} | Shortcode for this license.                                                               |
| text {: .kny-mono-font }       | {{ kny:godot String }} | License text.                                                                             |
| file {: .kny-mono-font }       | {{ kny:godot String }} | License file. Will load the license text from this file automatically if `text` is empty. |
| web {: .kny-mono-font }        | {{ kny:godot String }} | Web present of the license.                                                               |

#### Methods

{{ kny:godot PackedStringArray }} get_warnings() const {: .kny-mono-font }
:     Get warnings regarding this license, e.g. empty name or identifier, missing file, or missing text and file.

{{ kny:godot String }} get_license_text() const {: .kny-mono-font }
:     Either returns the license text or loads the text from a project file or a message that the text could not be loaded.

{{ kny:godot Dictionary }} serialize() const {: .kny-mono-font }
:     Serialize to dictionary.

[License](#componentlicense) deserialize(data: {{ kny:godot Dictionary }}) {: .kny-mono-font }
:     Load values from dictionary.

[License](#componentlicense) duplicate() const {: .kny-mono-font }
:     Returns a duplicate of itself.

## Changelog

### 2.0.0

*This release does not introduce breaking changes for users upgrading from 1.x.*

- New UI with a component sidebar, text filter, collapsible categories and warning indicators
- Add drag and drop support for resource paths and license files
- Add license suggestions based on license files found in component resource directories and common licenses
- Add indentation selection to the catalog menu
- Improve component and license validation and warnings
- Improve engine component license detection
- Improve automatic path updates when the catalog, license files or folders are moved
- `Licenses.set_license_data_filepath` now returns `Error` and saves the project settings
- Add `Component.License.get_warnings`

### 1.13.0

- Rename user-facing `Plugin` to `Addon`
- Rename project settings from `plugins/licenses/...` to `addons/licenses/...`, existing settings are migrated automatically

### 1.12.0

- Require Godot 4.8
- The UI is now an editor dock
- Remove `Project -> Tools -> Licenses...` menu item (to get it as a popup, make the dock floatable)

### 1.11.2

- Fix saving licenses on changing the project settings
- Changed default indentation to 4 spaces instead of none spaces, this should be a lot more VCS friendly.

### 1.11.1

- Add an editor command to open the licenses window

### 1.11.0

- Upgrade scenes to Godot 4.6
- Use `ResourceUID.ensure_path` for path comparisons
- Improve ProjectSettings changed handling

### 1.10.0

- Improve creation of license from plugin

### 1.9.3

- Fix filesystem context menu showing license file

### 1.9.2

- Make configuration file a basic project setting
- Fix leaked instances on editor exit
- Calculate min width of first elements in details avoiding text being cut off

### 1.9.1

- Improve error checking and cleanup code

### 1.9.0

- Require Godot 4.4
- Add UIDs for Godot 4.4
- Add right click context menu to filesystem, to show the license of a file or folder
- Internal editor restructure
- Deprecated `Licenses.DATA_FILE` use `Licenses.CFG_KEY_DATA_FILE` instead
- Change `Licenses.save` signature it is now returning `Error` instead of `int`

### 1.8.3

- Fix deleting the correct item when pressing the delete button

### 1.8.2

- Add option to configure the license file indentation

### 1.8.1

- Fix crash when running a project exported in release mode

### 1.8.0

- Require Godot 4.3
- Make use of @export for custom Nodes

### 1.7.8

- Detect movement of licenses json file

### 1.7.7

- Use absolute paths in preloads

### 1.7.6

- Fix scene id
- Code improvement

### 1.7.5

- Fix license file existing check

### 1.7.4

- Fix show engine component

### 1.7.3

- Fix component selection and right click menu

### 1.7.2

- Fix current selection of component on popup
- Change drag and drop behavior

### 1.7.1

- Add adjusting filepath of license files on moving
- Add more warnings
- Fix reloading UI if something was changed on moving

### 1.7.0

- Add renaming of paths when a file or folder gets renamed inside the editor
- Add right click menu to duplicate or delete items

### 1.6.1

- Workaround show engine components, calling static function is bugged

### 1.6.0

- Require Godot 4.2
- Add more values to plugin.cfg
- Add static typing in for loops
- Use static sorting function as lambda

### 1.5.0

- Removed overriden engine methods
- Creating a plugin component will now add the plugin path to paths
- Fix dragging/ double click crash
- Fix overriding project license file if another license file is loaded
- Add warning tooltip if a component paths does not exist
