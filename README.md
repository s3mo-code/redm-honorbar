# redm-honorbar

**The original honor bar from Red Dead Redemption 2 - back in RedM.**

Press the key and the game's own HUD shows the honor bar, your money, the location banner and a bigger minimap for
3 seconds, with the sound of the game - just like in the original game. No custom UI, no images, no framework: only
the HUD elements and natives that RDR2 already has.

![In game: location banner, honor bar, money and the bigger minimap](preview_ingame.jpg)

![The honor bar](preview.png)

## Author

Developed by S3.

## Features

- The original RDR2 honor bar (the game's own HUD element, not a copy)
- The original money display and a bigger (expanded) minimap at the same time
- The original location banner at the top: the game's own artwork of your town, district or state, with the time and
  the temperature (12 / 24 hours and °C / °F as set in the game)
- Hides again by itself after 3 seconds, like in the original game; pressing again keeps it open
- The original sound of the game when it opens and closes
- Your minimap setting comes back afterwards (unless you change it meanwhile, e.g. with
  [redm-mapmenu](https://github.com/s3mo-code/redm-mapmenu))
- Standalone: works with every framework (VORP, RSG, RedEM:RP ...)

## Default Keybinding

| Key | Action |
|---|---|
| Left `ALT` | Show the honor bar for 3 seconds |
| `/honor` | Show the honor bar for 3 seconds |

The key can be changed in the game settings (Key Bindings → "Honor Bar").

## Installation

1. Download this repository.
2. Put the folder `redm-honorbar` into your `resources` folder.
3. Add `ensure redm-honorbar` to your `server.cfg`.
4. Restart the server.

| Line | Meaning |
|---|---|
| `DatabindingAddDataInt(icon, "State", 12)` | value of the honor bar: `1` = lowest ... `16` = highest honor (`1`-`8` "bad" icon, `9`-`16` "good" icon) |
| `local SHOW_TIME = 3000` | how long it stays visible (ms) |


## Credits

- Databinding path (`RPGStatusIcons` → `HonorIcon` → `State`), HUD contexts and the minimap modes:
  [draobrehtom/redm-uiapps](https://github.com/draobrehtom/redm-uiapps) (`examples/snippets/honor_level.lua`,
  `docs/hud.md`, `docs/radar.md`).
- Sound names, zone names and the location artworks: [femga/rdr3_discoveries](https://github.com/femga/rdr3_discoveries)
  (`audio/frontend_soundsets`, `zones`, `useful_info_from_rpfs/textures` → `feed_location`).
