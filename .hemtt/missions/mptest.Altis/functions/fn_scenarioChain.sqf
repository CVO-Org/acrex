/*
* Author: Zorn
* The relay chains in the unattended two-player scenario (called by mptest_fnc_scenario on the server, uses its functions
* and variables). Both players stand where only the medium tower's place reaches both. There stands a relay now, and one
* more next to each player, all with much more power than the players' radios: player -> relay next to them -> middle ->
* relay next to the other player is the best way, and with one relay per transmission only the middle one is.
* The results belong to R03 and begin with "2P chain".
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call mptest_fnc_scenarioChain
*
* Public: No
*/

// mW
#define CHAIN_POWER 500000

private _fnc_setMax = {
    ["acrex_relay_set_maxRelays", _this, 0, "server"] call CBA_settings_fnc_set;
    uiSleep 3;
};

// only the three relays of this test
private _others = ((call acrex_relay_fnc_getRelays) select { _x get "active" }) apply { _x get "object" };
{ [_x, false] call acrex_relay_fnc_setRelayActive } forEach _others;

_farPositions call _fnc_goTo;
private _masts = [];
{
    _x set [2, 0];
    private _mast = createVehicle ["Land_TTowerSmall_1_F", _x, [], 0, "CAN_COLLIDE"];
    _mast setPosATL _x;
    _masts pushBack _mast;
    [_mast, [["height", 12], ["power", CHAIN_POWER], ["name", format ["Chain %1", _forEachIndex + 1]]]] call acrex_relay_fnc_addRelay;
} forEach [
    (_farPositions select 0) vectorAdd [15, 0, 0],
    (getPosATL _tower2) vectorAdd [0, 15, 0],
    (_farPositions select 1) vectorAdd [15, 0, 0]
];
(_masts apply { _x call _fnc_idOf }) params ["_id1", "_idMiddle", "_id2"];

// [quality, relays used] per direction
private _fnc_ways = {
    uiSleep 3;
    ([[_player1, _player2, 6] call _fnc_transmit, [_player2, _player1, 6] call _fnc_transmit]) apply { [_x select 1, _x select 3, _x select 0, _x select 14] }
};

1 call _fnc_setMax;
private _single = call _fnc_ways;
["R03", _single findIf { (_x select 0) <= 0 || { !((_x select 1) isEqualType 0) } } == -1,
    format ["chain: one relay per transmission | relays %1, per direction [quality, relay, first audible ms, gaps] %2", [_id1, _idMiddle, _id2], _single]] call _fnc_check;

3 call _fnc_setMax;
private _chain = call _fnc_ways;
["R03", (_chain apply { _x select 1 }) isEqualTo [[_id1, _idMiddle, _id2], [_id2, _idMiddle, _id1]],
    format ["chain: three relays in a row, both directions | [quality, relays, first audible ms, gaps] %1", _chain]] call _fnc_check;
["R03", (_chain select 0 select 0) > (_single select 0 select 0) && { (_chain select 1 select 0) > (_single select 1 select 0) } && { _chain findIf { (_x select 3) isNotEqualTo [] } == -1 },
    format ["chain: better than one relay, without gaps | one relay %1, chain %2", _single apply { _x select 0 }, _chain apply { _x select 0 }]] call _fnc_check;

// the relay next to the transmitter is destroyed while the chain carries the transmission
private _key = [_player2, "listen", [_player1 call _fnc_speakerId, _player1, _radio1, 12]] call _fnc_send;
uiSleep 5;
(_masts select 0) setDamage 1;
([_key, 32] call _fnc_answer) params [["_first", -1], ["_best", 0], ["_last", -1], ["_used", ""], "", "", ["_course", []], "", "", "", "", "", "", "", ["_gaps", []]];
["R03", _first >= 0 && { _gaps isEqualTo [] } && { !(_used isEqualTo "") } && { !(_id1 in ([_used, [_used]] select !(_used isEqualType []))) },
    format ["chain: a relay of it destroyed during a transmission, it goes on over the others | audible from %1 to %2 ms, gaps [ms, length] %3, relays at the end %4, best quality %5, course [ms, quality, dBm, relays] %6", _first, _last, _gaps, _used, _best, _course]] call _fnc_check;

{ [_x] call acrex_relay_fnc_removeRelay; deleteVehicle _x } forEach _masts;
{ [_x, true] call acrex_relay_fnc_setRelayActive } forEach _others;
