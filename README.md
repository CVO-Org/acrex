# ACRE Extended

ACRE Extended adds two things to [ACRE2](https://github.com/IDI-Systems/acre2): on-screen feedback about the languages people speak (Babel), and radio relays that carry transmissions further.

> [!NOTE]
> Early version. Features and settings can still change, and multiplayer is not tested with real players yet. See [Known limits](#known-limits).

## Babel feedback

With ACRE2's Babel, a mission can give players different languages. ACRE Extended shows you who speaks what:

- **Speaker icon** - an icon above people near you who speak a language other than the one you currently speak. It shows which language it is, or that you don't know it. The farther away they are, the smaller and fainter the icon.
- **Radio** - the language of a foreign radio transmission, at the side of the screen.

There is nothing to place in the mission: it works wherever Babel is set up. Each player can turn both parts on and off in the addon options.

## Radio relays

A relay picks up a radio transmission and passes it on. Two radios that can't reach each other, for example because of a mountain between them, can talk if both reach the relay. Players use their radios as usual; ACRE Extended uses the relay whenever it gives a better signal than the direct path.

### Relay towers

For mission makers and Zeus:

1. In the 3DEN editor or in Zeus, open the objects under **ACRE Extended > Radio Relays**.
2. Place a **Radio Relay (Medium)** or a **Radio Relay (Large)**. The large one has a higher antenna and more power.
3. Put it on high ground, with as few hills as possible between the relay and the players.

The relay works from the start of the mission. Its radios are on a terminal at the foot of the tower. A destroyed tower stops relaying.

### Radio Station Rack (Portable)

A case that players carry and set up themselves, as a radio station or as a relay. You need a **Radio Station Rack (Portable)** and a **PRC-117F, PRC-152, PRC-148, PRC-77 or SEM 70**. It relays over the radio's own antenna. With an ACRE2 **ground spike antenna** it reaches further, most of all with its mast. The case needs a larger backpack. There are cases in sand, olive, black and gray. Mission makers can also give out olive ones for just one kind of radio, by class name: `acrex_relay_portable_case_prc117f_olive`, `acrex_relay_portable_case_prc152_olive` and `acrex_relay_portable_case_prc148_olive`.

1. Set up the case: ACE self-interaction > **Equipment > Set up radio rack**. It opens by itself.
2. Mount the radio in the case and switch it on.
3. Switch the radio to Relay Mode: **Racks > Switch to Relay Mode**. A new case starts in Radio Operator Mode: players talk over its radio, and it passes nothing on. In Relay Mode it is the other way round, nobody can talk over it.
4. For more reach, set up a ground spike within 10 m of the case and choose **Connect to antenna** at the case. You can also do this before the radio is in. The case stays connected when you change the radio.
5. Close the lid if you like. The relay keeps working, but nobody can get at the radio until the lid is open again.

Every case has a station name: R1, R2 and so on, or one you give it under **Racks > Station name**.

To take it with you again, open the lid, take the radio out and choose **Pack up radio rack**. Mission makers can also place the case in 3DEN, with a radio and the ground spike connected from the start.

### Radio Station Rack (Desk)

A radio station for tents, bunkers and offices, placed in 3DEN or by Zeus. It takes one PRC-117F, PRC-152, PRC-148, PRC-77 or SEM 70, and everything on it is always in reach. Players talk over its radio like over a shared one, or switch it to Relay Mode. It has the antenna of a vehicle radio built in, and its cable reaches a ground spike up to 20 m away, for example on the roof.

In 3DEN you choose its look, the radio and channel it starts with, its mode, its station name, its speaker, which kinds of radios it takes, and whether it is connected to the nearest ground spike. The portable one has the same settings.

### Radio Station Rack (Tower)

A cabinet for one to five of these radios, placed in 3DEN or by Zeus. It only relays: nobody talks over its radios, and it has no speaker. Players can still change the radios and their channels, and connect the cabinet to a ground spike within 10 m. In 3DEN you choose how many radios it has room for, which ones are in it, and whether it stands on its feet, hangs on its own post or on a mast.

### Radio towers

Radio towers of the map can be used as antennas. At the foot of each one stands a small **connector box**. Put a Radio Station Rack next to it and choose **Connect to antenna**: it now sends and receives from the top of the tower. Each rack gets its own socket under the box, and the box has as many as the tower can take: six at the two large towers, four at the one on a concrete base, two at the small masts. Mission makers can change that for each kind of tower, from 1 to 6, in the CBA settings (ACREX - Towers). When the tower is destroyed, all racks are disconnected.

This works for five kinds of towers of the base game, on the map and placed in 3DEN. The CBA setting **Connector boxes on towers** (ACREX - Towers) decides which ones get a box at mission start: all, only those placed in 3DEN, or none.

### Speaker

The portable Radio Station Rack and the one for the desk have a built-in speaker. Switch it on at the radio in the menu **Racks**, and everybody nearby hears what the radio receives, also over a PRC-117F or PRC-77. It has its own volume and plays on with a closed lid. In Relay Mode it is silent.

### Zeus

Zeus can change every Radio Station Rack while the mission runs, also those that players have set up. Drop the module **ACRE Extended > Edit Radio Station Rack** on it. A window shows its radio, channel, mode, speaker, station name, antenna and forwarding. With **OK**, only what you have changed is applied.

Distance and a closed lid don't matter for Zeus. A radio that Zeus replaces or removes is deleted. Zeus Enhanced is not needed.

### Which radios

Two things decide which radios players can put in: the CBA settings (ACREX - Radio Station Racks), one per kind of radio, and the 3DEN attributes **Takes ...** of a single rack. Both have to allow it. For radios placed by mission makers or Zeus, only the 3DEN attributes count.

### Checks

Every Radio Station Rack has three checks in their menu **Checks**:

- **Check hardware**: is the radio on, which mode is it in, which antenna does it use?
- **Check relay signal strength (direct)**: which relays does it reach itself, and how well do both sides receive each other?
- **Check relay signal strength (chained)**: which ones does it reach over other relays, and how good is the signal at the end?

The last two also work for the radio you have in use: ACE self-interaction > the menu of your radios > **Radio check**. So you can find out why nobody answers: with a handheld you may hear a relay well while it doesn't hear you.

Two CBA settings decide who can use them: everyone, only UAV hackers, or nobody.

### Simple and Tuned

Mission makers choose in the 3DEN attribute **Forwarding** which frequencies a tower or a Radio Station Rack passes on:

- **Simple** (default): everything in the frequency range of its radios, for every side. That covers the PRC-117F, PRC-152 and PRC-148, but not the short-range PRC-343.
- **Tuned**: only the frequency each of its radios is set to. Sides with different frequencies stay separate. To change the frequency, players change the channel on the relay's radio.

The 3DEN attributes also set the radios and their starting channels: one radio in the medium tower, up to three in the large one. A Radio Station Rack passes on what its radio can, while that is in Relay Mode. Zeus can change its forwarding.

In a chain, every relay has to pass on the frequency. Relays that don't are left out.

### Relay chains

Relays also pass on to other relays, so a transmission can cross the map over several of them. The weakest section decides how far it gets. Each relay on the way costs 15 % of the quality that is left, so it sounds like a relayed transmission; mission makers change that with the CBA setting **Signal loss per relay**. The CBA setting **Relays per transmission** (ACREX - Relays) limits how many relays a transmission goes over: 3 by default, up to 8, and with 1 relays don't pass on to each other.

**Check relay** lists which other relays a relay is connected to and how strong the signal is. A connection can work in one direction only, for example when one relay has much more power. Give your relays a **Relay name** in their 3DEN attributes, and players see that name in the list.

## Known limits

- Multiplayer: tested on a local dedicated server with two clients, not yet with real players.
- The relay towers can't be edited with the Zeus module. Their Simple or Tuned can only be chosen in 3DEN or by script.
- The speaker needs a part of ACRE2 that is not meant for other mods. If a later version of ACRE2 changes it, the speaker is no longer offered, and the log says why.
- Many vehicle racks and relay radios in a mission make each signal request a little slower: ACRE2 goes through all racks to find a radio's antenna.

## Requirements

- [CBA_A3](https://steamcommunity.com/workshop/filedetails/?id=450814997)
- [ACRE2](https://steamcommunity.com/workshop/filedetails/?id=751965892)
- [ACE3](https://steamcommunity.com/workshop/filedetails/?id=463939057) for the Radio Station Racks, and to use the radios of a relay tower. Babel feedback and the towers themselves work without it.

## Building from source

Built with [HEMTT](https://github.com/BrettMayson/HEMTT), based on [ZRN-Mod-Template](https://github.com/OverlordZorn/ZRN-Mod-Template).

```
hemtt build
```
