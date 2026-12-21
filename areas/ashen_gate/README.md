# The Ashen Gate

Open `area.tscn` in Godot to inspect the complete area. Each of the six folders under `levels/` contains a `level.tscn` with placed instances of the reusable assets in `assets/native/scenes/`. The scene positions use the original world coordinates.

The native scenes supply terrain and placement data to the game. The level root stores section metadata, and placed assets expose their records in the Inspector. The `map.txt` and `level.gd` files remain as reference copies of the original definitions. The reusable backgrounds and audio are listed in `assets/native/catalog.tres`.

Run `area.tscn` with F6 to play the area. The normal game also uses the native area scenes. In the in-game editor, **Copy Level 1** followed by **Playtest** launches the area using the normal game systems.

The game retains the original room transition and encounter rules. Moving instances changes placement data, but changing the structure of rooms or scripted events also requires changes to the game rules.
