<!-- Steam Workshop description of the DEV item, converted to BBCode on every release (pre-release and full release).
     Edits on the Workshop page are overwritten - change this file instead.
     Delete this file to use ../description.md for the DEV item as well.
-->

# ACRE Extended - DEV Version
**This is the development version of ACRE Extended.**

It gets every pre-release before it reaches the stable version, so things may break, change or disappear. Use it to test new features and report what you find; for your missions and ops, use the stable version once it is released.

- **Don't load both versions at the same time.** They contain the same addons.
- The **Change Notes** tab of this page lists what each pre-release changed.

# What to test
- **Babel feedback**, in missions that use ACRE2's Babel languages: an icon above people who speak a language other than yours, and the language of foreign radio transmissions.
- **Relay towers**: in 3DEN or Zeus, place a tower from **ACRE Extended > Radio Relays** on high ground. Two radios that can't reach each other can now talk if both reach the tower.
- **Relay case**: deploy it with ACE self-interaction (**Equipment**), mount a PRC-117F, PRC-152 or PRC-148 and connect it to an ACRE2 ground spike antenna within 10 m.
- **Simple or Tuned**: a relay passes on everything its radios can receive, or only the channel they are set to. Mission makers choose that in 3DEN.
- **Coverage map**, a debug tool that only the DEV version has: a 3DEN module that shows on the map how far a radio reaches, with and without relays. While it calculates the map or the connections, it can hold up the radio signal on your own computer: use it for testing, not during an operation. Don't save it in missions meant for the stable version.

# Known limits
- **Multiplayer:** tested on a local dedicated server with two clients, not yet with real players. Reports from real sessions help the most.
- Relays don't pass on the short-range PRC-343.
- A transmission can go over several relays in a row, up to 3 by default. The mission settings can allow up to 8, or only 1.

# Requirements
- [CBA_A3](https://steamcommunity.com/workshop/filedetails/?id=450814997)
- [ACRE2](https://steamcommunity.com/workshop/filedetails/?id=751965892)
- [ACE3](https://steamcommunity.com/workshop/filedetails/?id=463939057) for the relay case and to use the radios of a relay tower

# Report bugs and feedback
- [GitHub issues](https://github.com/CVO-Org/acrex/issues)
- [Discord](https://discord.gg/V37bRTnbb8)

[GitHub: ACRE Extended](https://github.com/CVO-Org/acrex)
