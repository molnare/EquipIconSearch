# Searchable Icons

A World of Warcraft addon for **WoW Forever** that lets you search icons by name when you create or edit an Equipment Manager set, a macro, a transmog outfit or a guild bank tab (guild bank support is not yet tested in game).

When the icon popup opens, a **Search Icons** window appears beside it. Type to filter, click an icon to select it, then press the popup's **Okay** as usual.

![The Search Icons window beside the equipment set popup, filtered to icons matching "aura"](https://media.forgecdn.net/attachments/2379/721/untitled.png)

Formerly named **Equip Icon Search**; the addon folder is still called `EquipIconSearch`.

## Usage

- **Search:** every word you type must appear in the icon's file name, in any order, and partial words count. `holy aura` finds `spell_holy_devotionaura`; `sword`, `plate`, `frost` or `warrior` narrow things down quickly. A number finds the icon with that file ID.
- **Hover** an icon to see its file name and ID. The icon currently chosen is outlined.
- **Search Icons / Hide Search** (next to Okay) shows or hides the window. The choice is remembered.
- `/eis` does the same as the button.

## Installation

Install from CurseForge, or download the zip from the [Releases](../../releases) page and unzip it into `World of Warcraft\_forever_\Interface\AddOns`.

## Icon names

`IconNames.lua` maps icon file IDs to file names. It is generated from the community-maintained [wowdev/wow-listfile](https://github.com/wowdev/wow-listfile). That data is not covered by this addon's licence, and the listfile repository itself has no licence. To regenerate it after a game patch, download `verified-listfile-withcapitals.csv` from the listfile's latest release and run:

```
python tools/genicons.py verified-listfile-withcapitals.csv IconNames.lua <release-tag>
```

## Licence

The addon's code is released under the MIT licence; see [LICENSE](LICENSE).
