# ACRE Extended: design

What the mod is made of, how the parts fit together and why. This is the reference for building v0.2; the checklist with the progress is the [roadmap for v0.2](https://github.com/CVO-Org/acrex/issues/38).

How to read it:

- **Decided:** this is how it will be built. Text without a mark is decided too.
- **Proposed:** a suggestion that can still change.
- **Built that way:** a proposal that the code follows already. It can still change.
- **To check:** nobody has tried it in the game yet.

This document describes v0.2, which is in work. What is built and tested is in the [roadmap](https://github.com/CVO-Org/acrex/issues/38), what v0.1.0 can do in the README of that version.

1. [Overview](#1-overview)
2. [Terms](#2-terms)
3. [Radio Station Rack](#3-radio-station-rack)
4. [Housings](#4-housings)
5. [Antennas](#5-antennas)
6. [Modes](#6-modes)
7. [How players use it](#7-how-players-use-it)
8. [For mission makers](#8-for-mission-makers)
9. [How it is built](#9-how-it-is-built)
10. [To check first](#10-to-check-first)
11. [Open decisions](#11-open-decisions)
12. [Later](#12-later)

## 1. Overview

The mod has two independent parts:

- **Radio racks:** places where a radio can be mounted and then works as a radio station or as a relay. This document is about them.
- **Babel feedback:** shows who speaks which language. It has nothing to do with the racks and does not change in v0.2.

Everything about radios builds on one thing, the **Radio Station Rack (RSR)**:

| State | What it does |
|---|---|
| Empty | Nothing |
| Radio mounted | Works, over a short internal antenna |
| Radio mounted and external antenna connected | Works, over the external antenna, and reaches further |

What a working RSR does depends on the **mode** of its radio: in **Radio Operator Mode** players use it as a radio station, in **Relay Mode** it passes transmissions on. So a relay is not an object of its own. It is an RSR with a radio in Relay Mode.

## 2. Terms

| Term | Meaning |
|---|---|
| RSR | Radio Station Rack. Players see the full name, with the kind in brackets: (Portable), (Desk) or (Tower) |
| Station name | Name of one RSR, set by players, mission makers or Zeus, for example "Tower North". Without one: R1, R2, ... |
| Housing | The object around the rack: portable case, desk station, cabinet |
| Slot | Place for one radio. A housing has 1 to 5 |
| Internal antenna | Short antenna that belongs to the rack |
| External antenna | Antenna that is connected to the RSR: a ground spike or a tower |
| Connector box | Small box at the foot of a tower, where RSRs are connected to the tower's antenna |
| Ground spike | ACRE2's ground spike antenna, with or without its mast |
| Relay | RSR with at least one radio in Relay Mode. Receives and sends on the same frequency |
| Relay chain | A transmission that goes over several relays in a row |
| Gateway | Receives on one frequency and sends on another. Not part of v0.2 |

## 3. Radio Station Rack

An RSR is made of:

1. **A rack with 1 to 5 slots.** Each slot takes one radio that fits an ACRE2 rack.
2. **An internal antenna.** Always there, cannot be removed.
3. **A connection for an external antenna.** Optional. Proposed, built that way: one per RSR, shared by all its radios.
4. **A mode for each radio.** Not one for the whole RSR, so that housings with several radios can use both modes at the same time later.

### Radios

The radio is a real ACRE2 radio. Its frequency, channel, power and on / off switch are the ones set on the radio itself, there is no second menu for them.

Every RSR takes these five radios:

| Radio | ACRE2 rack | Frequencies | Speaker in ACRE2 |
|---|---|---|---|
| AN/PRC-117F | VRC-103 | 30 to 512 MHz | no |
| AN/PRC-152 | VRC-110 | 30 to 512 MHz | yes |
| AN/PRC-148 | VRC-111 | 30 to 512 MHz | yes |
| AN/PRC-77 | VRC-64 | 30 to 76 MHz | no |
| SEM 70 | SEM 90 | 30 to 80 MHz | yes |

ACRE2's other radios (AN/PRC-343, SEM 52 SL, BF-888S) have no rack there, so they can't be mounted.

Mission makers decide which of the five are allowed, with one CBA setting per radio. All are allowed by default. Proposed, built that way: a single RSR can be limited further in 3DEN.

Not every radio has to support Relay Mode. The config says for each radio whether it can relay (`canRelay`, exists in v0.1.0). All five radios of the table can. A radio that can't relay stays in Radio Operator Mode, and the action to switch isn't shown for it.

The AN/PRC-77 and SEM 70 are new in v0.2, the case of v0.1.0 only takes the other three. **To check:** a Tuned relay with a SEM 70 in its automatic mode, where the radio picks one of 16 frequencies for each transmission.

### Stationary

An RSR is put down and then stays where it is. That saves work: the signal between two relays that stand still is calculated once and kept. The way between a relay and a player is calculated again when the player moves.

An RSR that is carried, dragged or pushed away keeps working where it ends up, and its signals are calculated again. If it is then too far from its external antenna, the connection ends.

## 4. Housings

| Housing | Name for players | Slots | Relay Mode | Radio Operator Mode | Who sets it up | Model |
|---|---|---|---|---|---|---|
| Portable case | Radio Station Rack (Portable) | 1 | yes | yes | Players, mission makers, Zeus | built, with a lid |
| Desk station | Radio Station Rack (Desk) | 1 | yes | yes | Mission makers, Zeus | built |
| Cabinet | Radio Station Rack (Tower) | 1-5 | yes | no | Mission makers, Zeus | built |

### Portable case

- It is an item that players carry in a large backpack. They set it up and pack it up again.
- **The lid has to be open** to mount or take out the radio, to use it, to switch the mode and to set the speaker.
- **With the lid closed, what is running goes on:** the relay passes transmissions on, the speaker plays, the antenna stays connected.
- The antenna can be connected and disconnected with the lid closed, because the socket is on the outside.
- Proposed, built that way: it has a speaker and a handset in the model, like the desk station, so players see that it is also a radio station. Both are in the lid.
- It can only be packed up when the radio has been taken out.
- Case (180), AN/PRC-117F (120) and ground spike with mast (160) need 460 units of space. One player needs a Bergen (480) for that, or two share it. The weights can be fine-tuned later.
- **One universal item,** in four colours, takes every radio that is allowed. The mount in the model changes to fit the radio.
- **Cases for one kind of radio** also exist, but hidden (`scope = 1`): they are not in the arsenal or the editor lists. Mission makers who want them give them out by class name, in crates or loadouts. They can't be added to a limited ACE arsenal, because ACE only accepts items that are visible in the config.

| Action | Lid open | Lid closed |
|---|---|---|
| Mount or take out the radio | yes | no |
| Use the radio | yes | no |
| Switch the mode | yes | no |
| Speaker on / off, volume | yes | no |
| Connect or disconnect the antenna | yes | yes |
| Hear the speaker | yes | yes |
| Works as a relay | yes | yes |

### Desk station

- For tents, bunkers and offices. A low metal housing with one radio on top and a speaker with a handset below it.
- It has no lid, everything is always in reach.
- It can be connected to an external antenna like every RSR, with a longer cable of 20 m. The typical setup: the station stands on the ground floor of a building, and the ground spike, best with its mast, on the roof.
- Two nets need two stations side by side. One speaker for two radios would need a switch, and nobody could tell which radio is talking.

### Cabinet

- For towers. It stands on its feet, or hangs on its own post or on a mast.
- Mission makers choose how many radios it has room for, 1 to 5. Zeus can change that too, but not below a slot that holds a radio. Built that way.
- Its door only opens and closes. The radios can be reached either way. Built that way.
- It only works as a relay, so it has no speaker and nobody talks over it.
- Players can still change its radios and their channels, because in [Tuned](#relay-mode) the channel decides what is passed on.

## 5. Antennas

### Internal antenna

Every RSR has one, so that a radio in a rack works without anything else. Its reach is short, also because it is close to the ground.

In ACRE2 a radio in a rack has two antennas: its own and that of the **rack**. ACRE2 works out both and takes the better one. Its racks are made for vehicles and come with a vehicle antenna:

| Rack | Antenna | Length | Frequencies |
|---|---|---|---|
| VRC-103, VRC-110, VRC-111 | `ACRE_270CM_VEH_BNC` | 2.70 m | 30 to 514 MHz |
| VRC-64 | `ACRE_AS1729_38` | 3.39 m | 30 to 85 MHz |
| SEM 90 | `ACRE_FA80_BNC` | 1.66 m | 30 to 85 MHz |

On an RSR these would be so good that hardly anyone would need a ground spike. So the internal antenna is usually a shorter one:

| Housing | Internal antenna |
|---|---|
| Portable case, cabinet | The antenna the radio has when it is carried |
| Desk station | The vehicle antenna of ACRE2's rack, as it stands in a fixed place |

| Radio | Antenna when carried | Length |
|---|---|---|
| AN/PRC-117F | `ACRE_123CM_VHF_TNC` | 1.23 m |
| AN/PRC-152, AN/PRC-148 | `ACRE_100CM_VHF_TNC` | 1.00 m |
| SEM 70 | `ACRE_SEM70_LONG_BNC` | 1.03 m |
| AN/PRC-77 | `ACRE_AT271_38` | 2.88 m |

The AN/PRC-77 keeps its long antenna, because it is the one it comes with.

So the rack's antenna has to be taken off, and the radio's own one is left.

Tested in the game: this works for all five radios. The measured gain of the other antennas over the radio's own, in dB, on Altis at four distances from 0.5 to 10 km:

| Radio | Rack's vehicle antenna | Ground spike | Ground spike with mast |
|---|---|---|---|
| AN/PRC-117F | 2 to 8 | 2 to 7 | 1 to 17 |
| AN/PRC-152, AN/PRC-148 | 2 to 8 | 2 to 3 | -2 to 21 |
| AN/PRC-77 | -2 to 1 | -3 to 2 | -13 to 26 |
| SEM 70 | 1 to 4 | 1 to 4 | -1 to 18 |

Terrain decides more than the antenna. The mast helps most where a hill is in the way (2 km in this test). The vehicle antenna is about as good as a ground spike without mast, so on the same level only the mast is a clear gain for the desk station. On a roof the height of the building comes on top.

A rack also raises the power of the radio in ACRE2, whatever antenna it has: to 50 W for the AN/PRC-117F and AN/PRC-77, and to 20 W for the AN/PRC-152. It should do the same for the AN/PRC-148 (20 W) and the SEM 70 (40 W), but because of two bugs in ACRE2 they stayed at 5 W and 4 W in the test. The extra power only helps sending (4 to 12 dB), not receiving.

**Decided:** an RSR gives no extra power, a radio keeps the power it has when carried. An RSR is there for its speaker, for larger antennas and for relaying, and more power on top would make it too strong. A mount function of our own in ACRE2's rack config doesn't set the higher power for an RSR. Tested on a dedicated server with two players, for all five radios.

### Antennas and frequencies

ACRE2 has a table for every antenna: how well it sends and receives on each frequency and in each direction.

- **Outside its frequency range an antenna doesn't work at all.** There is no contact, not just a weaker one.
- **Within its range it isn't equally good everywhere.** For example, the 1 m antenna of the AN/PRC-148 and AN/PRC-152 is good from 30 to 150 MHz and bad around 300 MHz.
- Both ends count: the antenna of the sender and that of the receiver.
- ACRE2 also has a list for each antenna of the radios that can be connected to it.

The ground spike, with and without mast, covers 30 to 514 MHz, the frequencies of all five radios. Its plug (TNC) fits the AN/PRC-117F, AN/PRC-152 and AN/PRC-148, but not the AN/PRC-77 (3/8 inch) and the SEM 70 (BNC). ACRE2 connects those two without a warning, but they keep their own antenna, only at the place of the ground spike. The mod can put on the real one itself, tested in the game. In singleplayer the AN/PRC-77 gained from it only with the mast. The same goes for towers that use this antenna type. The AN/PRC-343 works at 2400 to 2483 MHz. No antenna of an RSR covers that, so an RSR can neither hear it nor relay it.

### External antennas

The RSR treats every external antenna the same way. Each kind has these values:

| Value | What for |
|---|---|
| ACRE2 antenna type | Gain and the frequencies it is made for |
| Position of the tip | Where the signal is calculated from |
| Point for the cable | Where the cable is plugged in |
| Number of RSRs | How many can be connected at the same time |

| Antenna | ACRE2 antenna type | Height | RSRs |
|---|---|---|---|
| Ground spike | `ACRE_243CM_VHF_TNC` | 2.43 m | 1 |
| Ground spike with mast | `ACRE_643CM_VHF_TNC` | 6.43 m | 1 |
| Tower with connector box | set per tower | 12 to 48 m | several |

### Connecting

- The action **Connect to antenna** lists every free antenna in reach, whatever kind it is, with distance and direction. Reach depends on the housing: 20 m for the desk station, 10 m for all others, as in ACRE2. It is one value per housing in the config, so it is easy to change later.
- A connected external antenna replaces the internal one. When it is disconnected, the internal one counts again.
- Proposed exception, built that way: on the desk station both count when a player talks, and ACRE2 takes the better one. For relaying only one is calculated, to save time: the external one, unless its tip is more than 2 m lower than that of the vehicle antenna.
- An antenna can be connected before a radio is mounted, and stays connected when the radio is changed. In v0.1.0 it needs a radio and the connection ends with it.
- "Connect to antenna" only lists antennas that fit the mounted radio.
- The connection ends when the antenna is destroyed or picked up, or when the RSR is moved out of reach.
- When players put a mast on the ground spike or take it off, the RSR stays connected.

### Cable

A cable is drawn from the RSR's socket to the connection point of the antenna. It hangs loose and lies on the ground. Every player sees it, also those who join later. It is laid again when the RSR is moved within reach.

It goes the direct way, so from inside a building it can run through a wall. That is accepted for v0.2. **To check:** how a 20 m cable looks in the game, also from a roof down to the ground floor.

### Towers and the connector box

Towers are normal objects of the game and often part of the map. They have no actions of ours and no point for a cable, and data stored on map objects can get lost. So players don't connect to the tower. They connect to a **connector box** at its foot, and the box stands for the tower's antenna.

- The box has a model of its own: a small utility box with its sockets on the underside. It hangs on its own post or on a mast of the tower, and the model can also be mounted on a wall.
- It has the list of connected RSRs, and one socket for the cable of each. Players connect at the RSR, with **Connect to antenna**.
- It has 1 to 6 sockets. The tower list says how many each kind of tower starts with, and mission makers can change it with one CBA setting per kind of tower.
- Several RSRs can be connected to one box, as real towers carry many antennas. ACRE2's ground spike remembers only one radio, so the box keeps a list of its own.
- The server places the boxes, on towers of the map as well as on towers placed in 3DEN.
- The known towers get their box at mission start. A CBA setting decides which ones: all, only towers placed in 3DEN, or none. Proposed default, built that way: all.
- If the tower is destroyed, all connections end and its box disappears.

A tower is known when it is in a list in the config. Other mods can add their towers. Each entry has:

| Value | Meaning |
|---|---|
| Model name | How the tower is recognised. Towers of the map don't always have a config class |
| Class name | To find towers placed in 3DEN, and for the name of the setting |
| Antenna height | Height of the tip above the tower's foot |
| Sockets | How many RSRs can be connected, 1 to 6 |
| Mounting | What the box hangs on: its own post, a mast, a wall or nothing |
| Place of the box | Position and direction. Without them the box stands beside the tower, at the first free side |

All towers use the antenna type of the ground spike with mast (`ACRE_643CM_VHF_TNC`).

| Tower | Antenna height | Sockets | Box |
|---|---|---|---|
| `TTowerSmall_1` | 12 m | 2 | on the mast |
| `TTowerSmall_2` | 16 m | 2 | on the mast |
| `Communication` | 30 m | 4 | on its own post |
| `TTowerBig_1` | 40 m | 6 | on its own post |
| `TTowerBig_2` | 48 m | 6 | on its own post |

The mod doesn't put cabinets on towers by itself. Mission makers and Zeus place them.

**To check:** where the boxes stand on real terrain.

## 6. Modes

- Every radio in an RSR has its own mode. Which modes it can have depends on the housing and on the radio.
- Where both are possible, it starts in **Radio Operator Mode**, so nobody sets up a relay by accident. In a cabinet it is always in Relay Mode.
- Players switch the mode at the RSR. Mission makers can set it in 3DEN.
- Proposed, built that way: the mode belongs to the slot. It stays when the antenna changes or another radio is mounted, as long as that radio supports it.

| | Radio Operator Mode | Relay Mode |
|---|---|---|
| Passes transmissions on | no | yes |
| Players talk over the radio | yes | no |
| Built-in speaker | yes | no (proposed, built that way) |
| Players change the radio's channel | yes | yes |
| [Checks](#checks): hardware and relay network | yes | yes |

### Radio Operator Mode

Players use the RSR like a radio that another person shares with them: go there, use the radio, listen and talk, without taking it out.

**Built-in speaker:**
- It can be switched on and off and has its own volume, in five steps. Proposed, built that way: at the start it is off, the volume 60 %.
- Who uses the radio hears it over the speaker like everybody else while it is on, not twice. Proposed, built that way.
- When it is on, everybody nearby hears what the radio receives, as a sound that comes from the RSR.
- It works for every radio, also for the AN/PRC-117F and AN/PRC-77, which have no speaker in ACRE2.

ACRE2 lets players on foot use a rack within 10 m. Tested with two players on one rack radio:

- Both can use it at the same time, and when one changes the channel, it changes for the other one too.
- While one talks, the other one can't. When both press the key at the same moment, both are accepted.
- A player who walks away loses the radio, the other one keeps it.

When both take the radio out at the same moment with ACRE2's own action, there are two radios afterwards. So an RSR has an action of its own for it, and the server decides who gets the radio. The same goes for mounting.

**To check:** how it sounds.

### Relay Mode

Nobody can talk over a radio in Relay Mode, so it is always clear what it does.

The relay receives a transmission and sends it again on the same frequency. It reaches the receiver directly or over further relays. Players use their radios as usual, the mod takes the relay when it gives a better signal than the direct way.

A relay works when:
1. a radio that can relay is mounted, switched on and in Relay Mode,
2. it forwards the frequency of the transmission,
3. the sender reaches the relay, and the relay reaches the receiver or the next relay.

An external antenna is not required any more. In v0.1.0 the portable case only works as a relay with a ground spike connected.

This exists in v0.1.0 and stays:

| | |
|---|---|
| **Simple** | Forwards everything in the frequency range of its radios, for every side |
| **Tuned** | Forwards only the frequency each of its radios is set to |
| **Relay chains** | Up to 3 relays per transmission by default, set with a CBA setting (1 to 8) |

#### Signal loss per relay

Today the weakest section alone decides the quality. Over three relays with a perfect signal, a voice sounds as clear as over none. Each relay should cost some quality, so that a relayed transmission reaches further but sounds like one.

- Every relay takes a fixed share of the quality that is left. With 15 %:

| Relays | Best possible quality |
|---|---|
| 0 (direct) | 100 % |
| 1 | 85 % |
| 2 | 72 % |
| 3 | 61 % |

- It is a share and not a fixed amount, so a weak signal gets worse but is never lost because of it. The reach of relays stays the same.
- The loss counts when the best way is chosen. With similar signals the direct way wins over a relay, and a short chain over a long one.
- The relay network check and the coverage map take it into account.
- A CBA setting sets the share, 0 % turns it off. Default: 15 %. It can be fine-tuned after listening to it in the game.

### Station name

Every RSR can have a name, for example "Tower North". It is shown in the checks, so players know which station they reach.

- Players set it at the RSR, on the portable case with the lid open. Mission makers set it in 3DEN, Zeus in the Zeus module.
- Without a name of its own, an RSR is called **R1**, **R2** and so on. The server numbers them in the order they are set up, and no number is used twice in a mission.
- The map grid is not shown. A check can also list relays of the other side, and the grid would give away where they are.
- Proposed, built that way: up to 20 characters. The name stays when the radio is changed, and is gone when the case is packed up.

### Checks

Three actions on the RSR, in both modes. In v0.1.0 they are one action, "Check relay", which only relays have.

**Check hardware:** does this RSR work?
- Is a radio mounted, and is it switched on?
- Which antenna is it using: the internal one or an external one? A missing external antenna is pointed out as a hint, not as a fault.
- Which mode is it in, and can the radio relay?

**Check relay signal strength (direct):** which relays does this RSR reach itself?
- It lists them with station name and signal strength, on the frequency the radio is set to.
- It shows both directions, because a contact can work one way only, for example when one side sends with much more power. "Tower North: you receive it well, it receives you badly."

**Check relay signal strength (chained):** which relays does it reach over other relays?
- It lists them with the way to get there and the signal strength at the end, with the loss of every relay: "Tower South, over Tower North and Hill 214".
- Proposed, built that way: only the best way to each relay, and only as many relays in a row as the setting **Relays per transmission** allows. All possible ways would be a very long list: with 6 relays there can be hundreds.

Each check takes a moment, with a progress bar. CBA settings decide who can use them, one for the hardware check and one for both network checks: **everyone**, **only UAV hackers** (the unit trait `UAVHacker`) or **nobody**.

## 7. How players use it

### Mobile relay station

The most important way to use the mod, and the first one that has to work completely. One player carries the portable case, a radio (for example an AN/PRC-117F) and a ground spike with mast.

1. Set up the case.
2. Set up the ground spike and its mast within 10 m.
3. Open the lid and mount the radio. Switch it on and set the channel.
4. Connect the case to the ground spike. The cable appears.
5. Switch to Relay Mode.
6. Check the hardware and the relay network, then close the lid.

To leave, do it the other way round: take the radio out, pack up the case, pick up the ground spike. Everything is back in the player's inventory.

### Mobile radio station

Steps 1 to 4 are the same, and the RSR stays in Radio Operator Mode. A radio operator talks over the radio in the case. With the speaker on, the people around it can listen.

### Finding out why nobody answers

At an RSR, the [checks](#checks) show what is missing. A **radio check** ([#23](https://github.com/CVO-Org/acrex/issues/23)) does the same as the network checks, direct and chained, but for the radio a player has in use. It is in the ACE self-interaction, in the menu of the radios. The setting for the network checks also decides who can use it (proposed, built that way).

### Using a tower

1. Set up the case at the foot of a tower, near its connector box.
2. Mount a radio and connect the case to the box.
3. Use it as a relay or as a radio station, now with the height of the tower.

This makes radio towers places worth taking and holding.

### Command post

The mission maker places a desk station in a tent, with a radio in it and connected to an antenna outside. The radio operator works at the desk, and the others hear the speaker.

## 8. For mission makers

### In 3DEN (proposed)

| Attribute | Housings |
|---|---|
| Radio at start, per slot, and its channel | all |
| Allowed radios (proposed, built that way) | all |
| Number of slots, mounting, door | cabinet |
| Mode at start, per slot | portable case, desk station |
| Connect to the nearest antenna at start | all |
| Forwarding: Simple or Tuned | all |
| Station name | all |
| Speaker on at start, volume | portable case, desk station |
| Lid open | portable case |
| Colour and wear | all |

### In Zeus

Zeus can place all housings and edit every RSR while the mission runs, also those that players have set up. The module works without Zeus Enhanced.

Proposed, built that way: one module, **Edit Radio Station Rack**. Zeus drops it on an RSR and a window shows the current values. Only what Zeus changes is applied.

| Value | Housings |
|---|---|
| Radio, per slot: none or one that fits | all |
| Channel, per slot (proposed, built that way) | all |
| Mode, per slot | portable case, desk station |
| Speaker on / off and volume | portable case, desk station |
| Station name | all |
| Antenna: connect to the nearest free one, or disconnect (proposed, built that way) | all |
| Number of slots | cabinet |
| Forwarding: Simple or Tuned | all |

- If Zeus changes a radio, the old one is deleted. It doesn't go to a player.
- The lid doesn't matter for Zeus.
- With this, Zeus can set up a working relay without a player.
- When a player has changed something while the window was open, the rules of the slot decide. What isn't possible any more is left out, and Zeus gets a message.

### Settings

| CBA setting | State |
|---|---|
| Relays on / off | exists |
| Radios players can mount in an RSR, one setting per radio. Mission makers and Zeus can still put in any (proposed, built that way) | new in v0.2 |
| Relays per transmission | exists |
| Signal loss per relay | new in v0.2 |
| Who can check the hardware: everyone, only UAV hackers, nobody | new in v0.2 |
| Who can check the relay network: everyone, only UAV hackers, nobody | new in v0.2 |
| Connector boxes on towers: all, only towers placed in 3DEN, none | new in v0.2 |
| Sockets of a connector box, one setting per kind of tower | new in v0.2 |

### Missions made with v0.1.0

v0.2 doesn't have to support them, because there are none. Class names and 3DEN attributes may change.

Proposed: the towers **Radio Relay (Medium)** and **Radio Relay (Large)** become towers with a connected RSR in Relay Mode. Then there is no second kind of relay beside the RSR.

## 9. How it is built

### Addons

| Addon | Job | State |
|---|---|---|
| `racks` | The RSR: slots, internal antenna, external antennas, connecting, cable, mode, speaker, Zeus module | new |
| `stations` | Housings that stay in one place: desk station, cabinet | new |
| `housings` | Models and looks of case, desk station, cabinet and connector box | new |
| `relay` | Signal over relays, chains, Simple / Tuned, the checks, the radio check | exists, "Check relay" is split in three |
| `relay_portable` | The case as an item: set up and pack up | exists, its racks, connecting and cable moved to `racks` |
| `relay_towers` | Tower list and connector boxes | new |
| `babel_feedback` | Babel feedback | exists, not changed |
| `debug` | Coverage map and other tools, only in DEV releases | exists |

`relay` asks an RSR three things and needs to know nothing else about it: which radios are in it, which of them are in Relay Mode, and where its antenna is and of which type. The same is true for every housing, so a new housing needs no change in the signal code.

### State of an RSR

The server decides, every machine knows the result. Players who join later get it too.

| Value | Changed by |
|---|---|
| Radios per slot | Server, at a player's request to mount or take out a radio |
| Connected antenna | Server, at a player's request or when the connection ends |
| Mode per slot | Server, at a player's request |
| Station name | Server, at a player's request |
| Speaker on / off, volume | Server, at a player's request |
| Lid | Server, at a player's request |

Two players can do something at the same time, for example connect two cases to the same ground spike. The server takes the first request and refuses the second with a message.

### What we know about ACRE2

- ACRE2 turns the signal quality (0 to 100 %) into sound: the lower the quality, the more noise and distortion. Players can switch the radio noise off in ACRE2's settings.
- The signal is calculated on the machine of the player who listens. Our relay code is hooked in there.
- ACRE2 racks take only certain radios. The universal case of v0.1.0 therefore has one rack per kind of radio, and only one of them can be used at a time.
- In v0.2 an RSR gets an ACRE2 rack only when a radio is mounted, and only the one for that radio. So a slot never has more than one rack, and an empty one has none. The object itself stays the same, so that its antenna, cable, mode and name don't have to be moved to a new one. It needs a mount action of our own, because ACRE2's action only exists where a rack is. Tested in singleplayer: adding a rack takes about 20 ms, removing it the same, and nothing that matters is left behind. The radio must be taken out first, because ACRE2 deletes a radio for good when its rack is removed. On a dedicated server it takes up to 45 ms, and two players always saw the same.
- ACRE2 tells the server up to 5 seconds late what is in a rack. Until then the server can find a radio twice or nowhere, and gives it a new ID or deletes it. Radios got lost this way in the test. So every RSR sends changes of its racks at once, as the portable case of v0.1.0 already does (`acre_sys_data_fnc_addHighPriorityId`).
- ACRE2 measures the 10 m to a rack from the middle of the object. A rack on a tall tower is out of reach from the ground, so racks are never put on the tower itself.
- For a radio a player has mounted, ACRE2 goes on naming that player as its place, and would end the ground spike connection when they walk away. Our code makes and checks the connection itself.
- A new radio needs a few seconds before it can be connected.

### Performance

- Signals between relays that stand still are kept.
- Signals from and to players are calculated again when they have moved, not on every request.
- The relay code must not require a relay to stand still. It only saves work when it does. That keeps the way open for vehicles.
- Finding the towers of a map happens once, at mission start. All at once it took 4.6 s on Altis, so the map is searched in squares of about 1 km, one per frame. On Altis (19 towers, 961 squares) that takes about 26 s, and the longest single step 69 ms.

### Tests

- Automatic tests for every part, in singleplayer and on a local dedicated server with two clients, one of which joins later.
- The whole way of the [mobile relay station](#mobile-relay-station) is one test, with the AN/PRC-117F.
- What only people can judge (sound, handling, looks) goes to the multiplayer test with real players, when v0.2 is done.

## 10. To check first

These come before the framework, because the answers can change the design:

| Question | Result | If it doesn't work |
|---|---|---|
| Can a radio in a rack use the short antenna it has when carried? | yes | |
| Can the AN/PRC-77 and SEM 70 use the ground spike's antenna? | yes, when the mod puts it on | |
| Does the external antenna also count when a player talks over the radio in the rack, and not only for the relay? | yes for all five radios | Put the antenna on the rack instead of the radio |
| Can the built-in speaker play radios without a speaker, with a volume of its own? | technically yes, it is built. How it sounds is open | Speaker only for the radios that have one in ACRE2 |
| Can several players use one rack radio like a shared radio? | yes, when the server decides who takes the radio out. Open: how it sounds | One player at a time |
| Can a rack be added when the radio is mounted, fast enough and without leftovers? | yes, also on a dedicated server, when changes are sent at once | One rack per allowed radio from the start, as in v0.1.0 |
| Can the extra power of ACRE2's racks be switched off? | yes, with a mount function of our own | Set it back after mounting |

The results are from 2026-12-16 on Altis, in singleplayer and on a local dedicated server with two players.

How the speaker works: ACRE2 asks each radio whether it plays over a speaker, where the sound comes from and how loud it is. It remembers for every radio which function gives the answer. Only for a radio that plays over a rack's speaker, the mod puts its own functions there, and takes them away again afterwards. Radios in the hand or in vehicles, and the functions of other mods, are never touched. If a later version of ACRE2 works differently, the speaker isn't offered and the log says so.

## 11. Open decisions

| Question | Proposal |
|---|---|
| Does the vehicle antenna of the desk station still count when an external antenna is connected? | Yes, the better one is used when a player talks. Built that way |
| What happens to the two relay towers of v0.1.0? | They become towers with a connected RSR |
| Who can use the checks by default? | Everyone. Built that way |
| Zeus: one module for everything, or one per value? | One, with everything in one window. Built that way |
| Can Zeus also change the channel and the antenna connection? | Yes. Built that way |
| Can a mission maker put in a radio that players aren't allowed to mount? | Yes. Built that way |
| Does the mod need the all-in-one crate ([#7](https://github.com/CVO-Org/acrex/issues/7))? | open, the whole idea is in question |

## 12. Later

Not part of v0.2:

- **Laying a cable by hand:** a player walks from the RSR to the antenna, and the cable follows that way, for example through a door.
- **Vehicles as relays.** A radio mounted in a vehicle passes transmissions on. More work for the game, because a moving relay has to be calculated again and again.
- **Own models for external antennas.** ACRE2's OE-303 antenna (`acre_oe_303`) is only an object to look at and has no radio function, so nothing builds on it.
- **Gateway:** receive on one frequency, send on another ([#11](https://github.com/CVO-Org/acrex/issues/11)).
- **Power supply and batteries** ([#9](https://github.com/CVO-Org/acrex/issues/9), [#25](https://github.com/CVO-Org/acrex/issues/25)).
- **Sabotage and jamming** ([#26](https://github.com/CVO-Org/acrex/issues/26), [#35](https://github.com/CVO-Org/acrex/issues/35)).
