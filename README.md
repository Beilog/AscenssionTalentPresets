# AscenssionTalentPresets

`AscenssionTalentPresets` is a World of Warcraft 3.3.5 addon for Project Ascension. It saves the character's currently spent talents and action bar contents as named presets, then restores them after talents are reset or a specialization is changed. Conquest of Azeroth's custom Character Advancement trees are supported directly, with legacy Wrath talent trees retained as a fallback.

## Install

1. Copy the `AscenssionTalentPresets` folder into your Ascension installation's `Interface/AddOns` directory.
2. Confirm that the final path is `Interface/AddOns/AscenssionTalentPresets/AscenssionTalentPresets.toc`.
3. Restart the client or reload the UI.
4. Enter `/atp` in chat.

The addon targets the Wrath 3.3.5 interface (`30300`). Enable **Load out of date AddOns** if the Ascension client reports a different interface version.

## Commands

- `/atp` — toggle the window
- `/atp save <name>` — save or overwrite the current build
- `/atp apply <name>` — apply a preset
- `/atp bars <name>` — restore only a preset's action bars
- `/atp barerrors` — list action bar slots that could not be restored
- `/atp list` — list presets
- `/atp delete <name>` — delete a preset
- `/atp cancel` — cancel an active application
- `/atp debug` — show the detected talent backend and CoA tree counts
- `/atp help` — print command help

## Saved data

Presets are stored per character in `AscenssionTalentPresetsDB`. CoA presets include the specialization ID and each Character Advancement entry ID, name, tree, position, and rank. Legacy presets retain their Wrath tab/index positions. Names are also stored so the addon can recover from simple tree reordering. Action bar records store spells by stable spell ID plus name/rank fallback, item IDs, macro definitions, equipment sets, companions, and intentionally empty slots.

## Known constraints

- The addon saves and reapplies tree nodes; it does not reset talents or activate an Ascension specialization.
- Applying a preset merges it into the current tree. The result can contain additional retained talents that were not in the saved preset.
- CoA nodes are added to Ascension's pending build one rank at a time. The player confirms the completed build with the native **Save Changes** button.
- Saved bars are restored only after that talent confirmation so newly learned CoA abilities are available in the spellbook.
- Action bar contents are saved; keybindings, bar positions, visibility, and ElvUI/Bartender profiles are not.
- Temporary possession slots 121–132 are deliberately left alone. Unknown custom action types are reported and their current destination slots are preserved.
- Missing saved macros are recreated when macro space is available. Items must be available to the client for their slots to be restored.
- Legacy talent purchases are also processed one point at a time so prerequisites and server updates remain in order.
- The addon pauses and exposes a **Continue** button when a change is not confirmed.
- Applying talents is blocked during combat.
