# Radio Station Racks for mission makers

> Describes v0.2, which is [in work](https://github.com/CVO-Org/acrex/issues/38) and not released yet.

What the objects look like and how players use them is on the page [Radio Station Racks](radio-racks.md).

- [A relay in five steps](#a-relay-in-five-steps)
- [3DEN attributes](#3den-attributes)
- [Radio towers](#radio-towers)
- [Zeus](#zeus)
- [CBA settings](#cba-settings)
- [Class names](#class-names)
- [Scripts](#scripts)

## A relay in five steps

1. Place a **Radio Station Rack** in 3DEN, from the list **Radio Station Racks**.
2. Choose its **Radio at start** and channel.
3. Set **Mode at start** to **Relay Mode**. The cabinet (Tower) is always in Relay Mode.
4. For more reach, place an ACRE2 ground spike antenna nearby and tick **Connect antenna at start** (portable: **Connect ground spike at start**).
5. Give it a **Station name**, so that players recognise it in the checks.

## 3DEN attributes

| Attribute | Portable | Desk | Tower |
|---|---|---|---|
| Radio and channel at start | yes | yes | per slot |
| Radio preset | yes | yes | yes |
| Takes ... (one per kind of radio) | yes | yes | yes |
| Mode at start | yes | yes | always Relay Mode |
| Forwarding: Simple or Tuned | yes | yes | yes |
| Station name | yes | yes | yes |
| Connect antenna at start | yes | yes | yes |
| Speaker on at start, speaker volume | yes | yes | no |
| Lid open | yes | no | no |
| Number of slots, mounting, door open | no | no | yes |
| Colour | by object | yes | yes |
| Wear | no | yes | yes |

**Forwarding**
- **Simple** (default): the relay passes on everything in the frequency range of its radios, for every side.
- **Tuned**: it passes on only the frequency each of its radios is set to. Use this when sides have different frequencies. Players change it with the channel of the radio.

**Connect antenna at start** takes the nearest free ground spike within reach. It doesn't connect to radio towers, that is up to the players or Zeus.

**Which radios fit:** players can put in a radio when both the CBA setting and the attribute **Takes ...** allow it. For radios you put in yourself, in 3DEN or as Zeus, only the attribute counts.

## Radio towers

Five kinds of radio towers of the base game get a connector box at mission start, those of the map as well as those you place. Racks next to it use the antenna at the top.

![Radio tower with its connector box](data/box_tower.jpg)

| Tower | Antenna height | Sockets |
|---|---|---|
| `Land_TTowerSmall_1_F` | 12 m | 2 |
| `Land_TTowerSmall_2_F` | 16 m | 2 |
| `Land_Communication_F` | 30 m | 4 |
| `Land_TTowerBig_1_F` | 40 m | 6 |
| `Land_TTowerBig_2_F` | 48 m | 6 |

The number of sockets says how many racks can be connected at the same time. Change it for each kind of tower in the CBA settings. On large maps it can take some time after the start until every tower has its box, about 26 seconds on Altis.

## Zeus

Zeus places all three racks and can edit every one during the mission, also those that players have set up.

Drop the module **ACRE Extended > Edit Radio Station Rack** on a rack. A window shows its radio, channel, mode, speaker, station name, antenna and forwarding, and for the cabinet the number of slots. With **OK**, only what you have changed is applied.

- The distance and a closed lid don't matter.
- A radio that you replace or remove is deleted.
- Zeus Enhanced is not needed.

## CBA settings

| Category | Setting | Default |
|---|---|---|
| ACREX - Radio Station Racks | Which radios players can put in, one setting per kind | all |
| ACREX - Relays | Enable radio relays | on |
| ACREX - Relays | Relays per transmission, 1 to 8 | 3 |
| ACREX - Relays | Signal loss per relay, 0 to 50 % | 15 % |
| ACREX - Relays | Who can check the hardware: everyone, only UAV hackers, nobody | everyone |
| ACREX - Relays | Who can check the relay network: everyone, only UAV hackers, nobody | everyone |
| ACREX - Towers | Connector boxes on towers: all known towers, only towers placed in 3DEN, none | all |
| ACREX - Towers | Sockets per tower, 1 to 6, one setting per kind | see [Radio towers](#radio-towers) |

The checks of the relay network also list relays of the other side, by name.

## Class names

Items for crates and loadouts. The portable rack needs a large backpack.

| Item | Class name |
|---|---|
| Portable, takes every allowed radio | `acrex_relay_portable_case_sand`, `_olive`, `_black`, `_gray` |
| Portable, only AN/PRC-117F | `acrex_relay_portable_case_prc117f_olive` |
| Portable, only AN/PRC-152 | `acrex_relay_portable_case_prc152_olive` |
| Portable, only AN/PRC-148 | `acrex_relay_portable_case_prc148_olive` |

The ones for a single kind of radio aren't in the arsenal and can't be added to a limited ACE arsenal. Give them out in crates or loadouts.

Objects:

| Object | Class name |
|---|---|
| Portable, set up | `acrex_relay_portable_deployed_sand`, `_olive`, `_black`, `_gray` |
| Desk | `acrex_stations_desk_station` |
| Tower | `acrex_stations_cabinet` |

## Scripts

Slots count from 0. Functions that change something can be called on any machine, the server does it.

```sqf
// the rack in slot 1 passes transmissions on ("operator": radio station)
[_rack, 0, "relay"] call acrex_racks_fnc_setMode;

// station name, at most 20 characters; "" for its number, for example R1
[_rack, "Tower North"] call acrex_racks_fnc_setName;

// speaker on, then its volume from 0.2 to 1
[_rack, 0, true] call acrex_racks_fnc_setSpeaker;
[_rack, 0, 0.6] call acrex_racks_fnc_setSpeaker;

// what is it doing?
private _mode = [_rack, 0] call acrex_racks_fnc_getMode;                  // "operator" or "relay"
private _radios = [_rack] call acrex_racks_fnc_getRadios;                 // radio IDs, "" for an empty slot
private _antenna = [_rack] call acrex_racks_fnc_getExternalAntenna;       // objNull without one
```

CBA events on every machine:

| Event | Arguments |
|---|---|
| `acrex_racks_modeChanged` | object, slot, mode |
| `acrex_racks_nameChanged` | object, name |
