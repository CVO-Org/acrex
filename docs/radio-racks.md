# Radio Station Racks

> Describes v0.2, which is [in work](https://github.com/CVO-Org/acrex/issues/38) and not released yet.

A Radio Station Rack is a place for a radio that stands somewhere. Put a radio in, and it works as a **radio station** that several players share, or as a **relay** that passes transmissions on.

![A portable rack, a desk station and a cabinet next to a soldier](data/overview.jpg)

| | Portable | Desk | Tower |
|---|---|---|---|
| Radios | 1 | 1 | 1 to 5 |
| Players can carry it | yes | no | no |
| Radio station | yes | yes | no |
| Relay | yes | yes | yes |
| Built-in speaker | yes | yes | no |
| Cable to an antenna | 10 m | 20 m | 10 m |

All of them take the AN/PRC-117F, AN/PRC-152, AN/PRC-148, AN/PRC-77 and SEM 70, unless the mission maker allows fewer. You need [ACE3](https://steamcommunity.com/workshop/filedetails/?id=463939057) to use them.

- [The objects](#the-objects)
- [Set up a relay](#set-up-a-relay)
- [Set up a radio station](#set-up-a-radio-station)
- [Antennas](#antennas)
- [Speaker](#speaker)
- [Nobody answers?](#nobody-answers)

## The objects

### Portable

![Open portable rack with an AN/PRC-117F](data/portable_open.jpg)

A case that you carry in a large backpack and set up where you need it. The lid has to be open to reach the radio. When you close it, everything that is running goes on: the relay, the speaker and the connection to the antenna.

![Closed portable rack](data/portable_closed.jpg)

There are four colours: gray, olive, black and sand.

![Portable racks in four colours](data/portable_colours.jpg)

The mount inside changes with the radio. From left to right: AN/PRC-117F, AN/PRC-152, AN/PRC-148, AN/PRC-77 and SEM 70.

![Portable racks with the five radios](data/portable_radios.jpg)

### Desk

![Desk station](data/desk.jpg)

For tents, bunkers and offices. It has no lid, so everything is always in reach. It has the antenna of a vehicle radio built in, and its cable is 20 m long, enough for a ground spike on the roof. Mission makers and Zeus place it.

![Desk stations with the five radios](data/desk_radios.jpg)

### Tower

![Cabinets for one, three and five radios](data/tower_sizes.jpg)

A cabinet for one to five radios. It only relays, so nobody talks over its radios. You can still change the radios and their channels. Mission makers and Zeus place it.

![Closed cabinet](data/tower_closed.jpg)

It stands on its feet, or hangs on its own post or on a mast.

![Cabinet on its feet, on a post and on a mast](data/tower_mountings.jpg)

### Connector box

![Connector box with its sockets](data/box.jpg)

A small box at the foot of a radio tower. It isn't a rack itself: here you connect your rack to the antenna at the top of the tower. Each rack gets its own socket on the underside, the numbers on the front count them.

![Racks connected to a connector box](data/box_connected.jpg)

## Set up a relay

You need a portable rack, a radio and, for more reach, ACRE2's ground spike antenna, best with its mast.

![Portable rack connected to a ground spike with mast](data/portable_antenna.jpg)

1. **Set up the rack:** ACE self-interaction > **Equipment > Set up radio rack**. It opens by itself.
2. **Put the radio in:** interact with the rack and mount it. Switch it on and set its channel.
3. **Connect the antenna:** set up the ground spike within 10 m, then choose **Connect to antenna** at the rack.
4. **Switch to Relay Mode:** **Racks > Switch to Relay Mode**. A new rack starts in Radio Operator Mode and passes nothing on.
5. **Check it:** **Checks > Check hardware** tells you whether something is missing.
6. Close the lid if you like.

Other players don't have to do anything. Their radios use the relay when it gives a better signal than the direct way.

To leave, open the lid, take the radio out and choose **Pack up radio rack**. Don't forget the antenna.

**Good to know**
- Nobody can talk over a radio in Relay Mode.
- Put the relay where both sides can reach it, for example on a hill between them.
- Several relays can pass a transmission on one after the other. Each one costs some sound quality.
- Give it a name under **Racks > Station name**, so that others know which relay they reach. Without one it is called R1, R2 and so on.
- The mission maker decides whether a relay passes on everything its radio can receive, or only the channel it is set to.

## Set up a radio station

Do the same as for a relay, but stay in **Radio Operator Mode**. Then use the radio in the rack like one that somebody shares with you. Several players can use it at the same time.

## Antennas

| Antenna | When to use it |
|---|---|
| Built in | Always there, for short distances |
| Ground spike | More reach for most radios. Takes one rack |
| Ground spike with mast | Best where a hill is in the way. Takes one rack |
| Radio tower | Much higher than everything else. Takes several racks |

**Connect to antenna** lists every free antenna in reach, with distance and direction. You can also connect it before a radio is in, and it stays connected when you change the radio. The connection ends when the antenna is destroyed or picked up.

### Radio towers

![Radio tower with its connector box](data/box_tower.jpg)

1. Find the connector box at the foot of the tower.
2. Set up your rack within 10 m of it.
3. Choose **Connect to antenna** at the rack.

Now your rack sends and receives from the top of the tower. When the tower is destroyed, all racks are disconnected.

## Speaker

The portable rack and the desk station have a built-in speaker. Switch it on at the radio, in the menu **Racks**, and everybody nearby hears what it receives. It has its own volume and plays on with a closed lid. In Relay Mode it is silent.

## Nobody answers?

Every rack has three checks in the menu **Checks**:

| Check | What it tells you |
|---|---|
| **Check hardware** | Is the radio on, which mode is it in, which antenna does it use? |
| **Check relay signal strength (direct)** | Which relays does it reach itself, and how well in each direction? |
| **Check relay signal strength (chained)** | Which relays does it reach over others, and over which ones? |

The last two also work for the radio you have in use: ACE self-interaction > the menu of your radios > **Radio check**.

Look at both directions. You may hear a relay well while it doesn't hear you, because it sends with more power. Then move, use a better antenna or a stronger radio.

Mission makers can limit who can use the checks.
