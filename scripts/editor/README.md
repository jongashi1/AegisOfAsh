# Local level editor

Choose **Editor** on the title screen.

- Select a catalogue entry and paint on the grid with the left mouse button.
- Right click to erase both terrain and objects in a cell.
- Use the arrow keys to pan. The wheel pans vertically, and Shift with the wheel pans horizontally.
- **Size** changes the grid dimensions. Shrinking removes cells and objects outside the new bounds.
- **Add catalogue entry** creates a named, colored variation of an existing terrain or object behavior.
- **Copy Level 1** creates an editable copy of the original terrain, checkpoints and enemy placements. The original game files remain separate.
- **Playtest** previews movement, collision, hazards, checkpoints and the exit. Escape returns to editing. The preview uses simple enemy contact behavior.
- **Save** writes a named JSON file in `user://custom_levels`. **Load** lists those files. Saving the same name replaces that local file.

The catalogue is stored locally in `user://level_catalog.json`. Each saved level also includes its catalogue definitions. Online publishing and downloads are not connected.
