# ACRE Extended

ACRE Extended adds two things to [ACRE2](https://github.com/IDI-Systems/acre2): on-screen feedback about the languages people speak (Babel), and radio relays that carry transmissions further.

> [!NOTE]
> Early version. Features and settings can still change, and multiplayer is not tested yet. See [Known limits](#known-limits).

## Babel feedback

With ACRE2's Babel, a mission can give players different languages. ACRE Extended shows you who speaks what:

- **Speaker icon** - an icon above people near you who speak a language other than the one you currently speak. It shows which language it is, or that you don't know it.
- **Radio** - the language of a foreign radio transmission, at the side of the screen.
- **Own language reminder** - a hint while you speak a language that isn't your own, so you don't forget to switch back.

There is nothing to place in the mission: it works wherever Babel is set up. Each player can turn the parts on and off in the addon options.

## Radio relays

A relay picks up a radio transmission and passes it on. Two radios that can't reach each other, for example because of a mountain between them, can talk if both reach the relay. Players use their radios as usual; ACRE Extended uses the relay whenever it gives a better signal than the direct path.

### Relay towers

For mission makers and Zeus:

1. In the 3DEN editor or in Zeus, open the objects under **ACRE Extended > Radio Relays**.
2. Place a **Radio Relay (Medium)** or a **Radio Relay (Large)**. The large one has a higher antenna and more power.
3. Put it on high ground, with as few hills as possible between the relay and the players.

The relay works from the start of the mission. Its radios are on a terminal at the foot of the tower. A destroyed tower stops relaying.

### Relay case

A relay that players carry and set up themselves. You need a **Relay Case**, a **PRC-117F, PRC-152 or PRC-148**, and an ACRE2 **ground spike antenna**, with or without its mast. The case needs a larger backpack.

1. Set up the case: ACE self-interaction > **Equipment > Deploy relay case**.
2. Set up the ground spike within 10 m of the case.
3. Mount the radio in the case and switch it on.
4. Interact with the case: **Connect to ground spike**.

To take it with you again, take the radio out and choose **Pack up relay case**. Mission makers can also place the case in 3DEN, with a radio and the ground spike connected from the start.

## Known limits

- Multiplayer and dedicated servers are not tested yet.
- A relay passes on every frequency. You can't limit it to one channel or one side.
- A transmission goes over one relay at most. Relays don't pass on to other relays.

## Requirements

- [CBA_A3](https://steamcommunity.com/workshop/filedetails/?id=450814997)
- [ACRE2](https://steamcommunity.com/workshop/filedetails/?id=751965892)
- [ACE3](https://steamcommunity.com/workshop/filedetails/?id=463939057) for the relay case, and to use the radios of a relay tower. Babel feedback and the towers themselves work without it.

<!-- workshop-skip -->
## Building from source

Built with [HEMTT](https://github.com/BrettMayson/HEMTT), based on [ZRN-Mod-Template](https://github.com/OverlordZorn/ZRN-Mod-Template).

```
hemtt build
```
<!-- /workshop-skip -->
