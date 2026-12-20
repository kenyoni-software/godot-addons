---
description: "POT generation with files, directories and filters."
---

# POT Generation

Download: [**GitHub**](https://github.com/kenyoni-software/godot-addons/releases)

POT generation with files, directories and filters.

The filters are applied as glob patterns, for example:

- `*.gd` to include all GDScript files
- `*.tscn` to include all scene files

You can split multiple patterns with commas, for example: `*.gd,*.tscn`.

## Compatibility

| Godot | Version       |
| ----- | ------------- |
| 4.8   | >= 1.3.0      |
| 4.7   | 1.0.0 - 1.2.0 |
| 4.6   | 1.0.0 - 1.2.0 |
| 4.5   | 1.0.0 - 1.1.1 |
| 4.4   | 1.0.0 - 1.1.1 |
| 4.3   | 1.0.0 - 1.1.1 |
| 4.2   | 1.0.0 - 1.1.1 |

## Screenshot

![POT generation screenshot](pot_generation/pot_generation.png "POT Generation")

## Changelog

### 1.4.0

- Rename project setting from `plugins/kenyoni/pot_generation/paths` to `addons/kenyoni/pot_generation/paths`, the existing setting is migrated automatically

### 1.3.0

- Require Godot 4.8
- Updated the template generation wiring
- Added `Add Project Title` option
- Exclude always UID (`.gd.uid`) files from POT generation

### 1.2.0

- Require Godot 4.6
- Upgrade scenes to Godot 4.6
- Improve ProjectSettings changed handling

### 1.1.1

- Fix: Refresh tree when filter changed

### 1.1.0

- Keep translation files from the Godot POT generation, if the plugin has not yet any configuration
- Disable filter input on files

### 1.0.0

- Initial release
