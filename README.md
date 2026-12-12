# ACRE Extended

Extensions for [ACRE2](https://github.com/IDI-Systems/acre2).

> [!NOTE]
> Work in progress - nothing below is implemented yet.

## Babel

ACRE2's Babel lets a mission define which languages a player speaks and understands. A player who speaks several languages switches between them with a keybind, but gets little feedback about it: interpreters often forget to switch back after a conversation, or don't notice that the people around them speak another language.

ACRE Extended adds that feedback:

- **Speaker icon** - while someone near you speaks a language other than the one you currently speak, an icon floats above them.
  - You know the language: the icon shows which one.
  - You don't know it: the icon marks it as an unknown language.
- **Radio** - when someone speaks a foreign language over the radio, a radio icon and the language are shown at the side of the screen.
- **Own language reminder** - while you don't speak your default language, the HUD shows which language you speak.
- **Zeus** - Zeus sees the current language of every player.

## Requirements

- [CBA_A3](https://steamcommunity.com/workshop/filedetails/?id=450814997)
- [ACRE2](https://steamcommunity.com/workshop/filedetails/?id=751965892)

<!-- workshop-skip -->
## Building from source

Built with [HEMTT](https://github.com/BrettMayson/HEMTT), based on [ZRN-Mod-Template](https://github.com/OverlordZorn/ZRN-Mod-Template).

```
hemtt build
```
<!-- /workshop-skip -->
