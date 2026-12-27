extends RefCounted

## Common license suggestions shown in the component's license menu.
## Each entry has an `identifier` and a `name`. An optional `text` can be
## provided for licenses that can be used without any modifications.
const LICENSES: Dictionary = {
    "MIT": {
        "identifier": "MIT",
        "name": "MIT License",
    },
    "Apache-2.0": {
        "identifier": "Apache-2.0",
        "name": "Apache License 2.0",
    },
    "GPL-3.0": {
        "identifier": "GPL-3.0",
        "name": "GNU General Public License v3.0",
    },
    "GPL-2.0": {
        "identifier": "GPL-2.0",
        "name": "GNU General Public License v2.0",
    },
    "LGPL-3.0": {
        "identifier": "LGPL-3.0",
        "name": "GNU Lesser General Public License v3.0",
    },
    "AGPL-3.0": {
        "identifier": "AGPL-3.0",
        "name": "GNU Affero General Public License v3.0",
    },
    "BSD-3-Clause": {
        "identifier": "BSD-3-Clause",
        "name": "BSD 3-Clause License",
    },
    "BSD-2-Clause": {
        "identifier": "BSD-2-Clause",
        "name": "BSD 2-Clause License",
    },
    "MPL-2.0": {
        "identifier": "MPL-2.0",
        "name": "Mozilla Public License 2.0",
    },
    "ISC": {
        "identifier": "ISC",
        "name": "ISC License",
    },
    "Unlicense": {
        "identifier": "Unlicense",
        "name": "The Unlicense",
    },
    "CC0-1.0": {
        "identifier": "CC0-1.0",
        "name": "CC0 1.0 Universal",
    },
    "Zlib": {
        "identifier": "Zlib",
        "name": "zlib License",
    },
    "OFL-1.1": {
        "identifier": "OFL-1.1",
        "name": "SIL Open Font License 1.1",
    },
    "Proprietary": {
        "identifier": "Proprietary",
        "name": "Proprietary",
    },
}

## Finds a common license by identifier, ignoring case.
static func find_by_identifier(identifier: String) -> Dictionary:
    var identifier_lower: String = identifier.to_lower()
    for entry: Dictionary in LICENSES.values():
        if str(entry["identifier"]).to_lower() == identifier_lower:
            return entry
    return {}
