/*
* Author: Zorn
* The relay chains in the unattended two-player scenario (called by mptest_fnc_scenario on the server, uses its functions
* and variables). Both players stand where only the medium tower's place reaches both. There stands a relay, and one more
* next to each player, as strong as the players' radios but with a better antenna: the best way goes over the middle one
* and at least one of the others, and with one relay per transmission over the middle one only. A relay that doesn't make
* the way better is left out, so the checks compare the quality with and without a chain, not a number of relays. The antennas are low: at 12 m the outer two reached each other.
* The results belong to R03 and begin with "2P chain".
*
* Stages:
*   "before"  before client 2 joins: places the three relays
*   "join"    client 2 has joined: its map of the relays and how long it took, the chain in both directions; removes them
*   "masts"   only places the relays as "main" does, for mptest_fnc_scenarioTuned: mptest_chainMasts, mptest_chainIds,
*             mptest_chainNeeded (no other way without the middle one), mptest_chainOthers (relays it switched off)
*   "main"    one relay per transmission against a chain, the middle relay switched off, one destroyed while in use
*
* Arguments:
* Stage <STRING>
*
* Return Value:
* None
*
* Example:
* "main" call mptest_fnc_scenarioChain
*
* Public: No
*/

// mW
#define CHAIN_POWER 5000
#define TRANSMISSION 12
// antennas in metres: the first height is also the one for the late joiner
#define CHAIN_HEIGHT 6
#define CHAIN_HEIGHTS [CHAIN_HEIGHT, 3, 1.5]

private _stage = _this;

if ( _stage isEqualTo "before" ) then {
    private _far = [_player1, "farPair", [relay_medium, mptest_candidates getOrDefault ["medium", []], _radio1], 300] call _fnc_ask;
    ["R03", "INFO", format ["2P chain: places out of direct range | [A, B, direct dBm, A to relay, relay to B, limit dBm, pairs calculated, ms per path] %1", _far]] call mptest_fnc_log;
    mptest_chainPlaces = if ( _far isEqualTo [] ) then { [] } else { [_far select 0, getPosATL relay_medium, _far select 1] };
};
if ( mptest_chainPlaces isEqualTo [] ) exitWith {
    ["R03", "INFO", format ["2P chain: not tested (%1), no points out of direct range", _stage]] call mptest_fnc_log;
};
mptest_chainPlaces params ["_placeA", "", "_placeB"];

private _fnc_place = { // antenna height in metres
    private _height = _this;
    mptest_chainMasts = [];
    {
        private _pos = _x vectorAdd ([[15, 0, 0], [0, 15, 0], [15, 0, 0]] select _forEachIndex);
        _pos set [2, 0];
        private _mast = createVehicle ["Land_TTowerSmall_1_F", _pos, [], 0, "CAN_COLLIDE"];
        _mast setPosATL _pos;
        mptest_chainMasts pushBack _mast;
        [_mast, [["height", _height], ["power", CHAIN_POWER], ["name", format ["Chain %1", _forEachIndex + 1]]]] call acrex_relay_fnc_addRelay;
    } forEach mptest_chainPlaces;
};
private _fnc_remove = {
    { [_x] call acrex_relay_fnc_removeRelay; deleteVehicle _x } forEach mptest_chainMasts;
    uiSleep 3;
};
private _fnc_setMax = {
    ["acrex_relay_set_maxRelays", _this, 0, "server"] call CBA_settings_fnc_set;
    uiSleep 3;
};
private _fnc_stand = {
    [_player1, "teleport", [_placeA]] call _fnc_ask;
    [_player2, "teleport", [_placeB]] call _fnc_ask;
    uiSleep 5;
};
// per direction [quality, relays used, first audible ms, gaps [ms, length]]
private _fnc_ways = {
    uiSleep 3;
    private _answers = [[_player1, _player2, 6] call _fnc_transmit, [_player2, _player1, 6] call _fnc_transmit];
    _answers apply { [_x select 1, _x select 3, _x select 0, _x select 14] }
};

// both directions over more than one relay, and that better than over a single one
private _fnc_isBetter = {
    params ["_chain", "_single"];
    [0, 1] findIf {
        (_chain select _x) params ["_quality", "_used"];
        !(_used isEqualType []) || { _quality <= (_single select _x select 0) }
    } == -1
};

if ( _stage isEqualTo "before" ) exitWith { CHAIN_HEIGHT call _fnc_place };

if ( _stage isEqualTo "join" ) exitWith {
    (mptest_chainMasts apply { _x call _fnc_idOf }) params ["_id1", "_idMiddle", "_id2"];

    // before the first transmission, so nothing has asked for the map but the client itself
    private _maps = [_player1, _player2] apply { ([_x, "chainMap"] call _fnc_ask) param [0, []] };
    private _map2 = _maps select 1;
    ["R03", _map2 param [0, false], format ["chain: late joiner has its map of the relays | client 2: %1 s after its mission start, %2 s after ACRE2 had loaded the terrain, %3 links on %4 frequencies, %5 requests; client 1 [ready, s, s, links, frequencies, requests] %6",
        _map2 param [1, -1], _map2 param [2, -1], _map2 param [3, -1], _map2 param [4, -1], _map2 param [5, -1], _maps select 0]] call _fnc_check;

    call _fnc_stand;
    // the chain first: client 2 has received nothing before
    private _chain = call _fnc_ways;
    1 call _fnc_setMax;
    private _single = call _fnc_ways;
    3 call _fnc_setMax;
    ["R03", [_chain, _single] call _fnc_isBetter,
        format ["chain: late joiner, both directions better over several relays than over one | relays %1, [quality, relays, first audible ms, gaps] with a chain %2, with one relay %3", [_id1, _idMiddle, _id2], _chain, _single]] call _fnc_check;
    call _fnc_remove;
};

// ---------------------------------------------------------------- "main": only the three relays of this test
private _others = ((call acrex_relay_fnc_getRelays) select { _x get "active" }) apply { _x get "object" };
{ [_x, false] call acrex_relay_fnc_setRelayActive } forEach _others;
mptest_chainMasts = [];
private _ids = [];
call _fnc_stand;

// without the middle relay there must be no other way, measured by both clients (the direct one: see "places out of direct
// range"). The highest antennas for which that's true
3 call _fnc_setMax;
private _needed = false;
{
    private _height = _x;
    // new relays: a place less than 5 m away counts as the same one
    call _fnc_remove;
    _height call _fnc_place;
    _ids = mptest_chainMasts apply { _x call _fnc_idOf };
    uiSleep 5;
    private _links = [
        [_player1, "chainLinks", [_radio1, _ids select 0, _ids select 2], 60] call _fnc_ask,
        [_player2, "chainLinks", [_radio2, _ids select 2, _ids select 0], 60] call _fnc_ask
    ];
    _needed = _links findIf { !(_x param [0, false]) } == -1;
    ["R03", "INFO", format ["2P chain: antennas at %1 m, the middle relay is needed: %2 | per client [no contact, limit dBm, [relay next to it > other outer relay, back, own radio > other outer relay, back] in dBm] %3", _height, _needed, _links]] call mptest_fnc_log;
    if ( _needed ) then { break };
} forEach CHAIN_HEIGHTS;
if ( _stage isEqualTo "masts" ) exitWith {
    mptest_chainIds = _ids;
    mptest_chainNeeded = _needed;
    mptest_chainOthers = _others;
};
if ( !_needed ) then { ["R03", "INFO", "2P chain: middle relay switched off | condition not met, not tested: the others have contact without it"] call mptest_fnc_log };
mptest_chainMasts params ["_mast1", "_mastMiddle"];
_ids params ["_id1", "_idMiddle", "_id2"];

1 call _fnc_setMax;
private _single = call _fnc_ways;
["R03", _single findIf { (_x select 0) <= 0 || { (_x select 1) isNotEqualTo _idMiddle } } == -1,
    format ["chain: one relay per transmission, only the middle one | relays %1, per direction [quality, relay, first audible ms, gaps] %2", [_id1, _idMiddle, _id2], _single]] call _fnc_check;

3 call _fnc_setMax;
private _chain = call _fnc_ways;
["R03", [_chain, _single] call _fnc_isBetter && { _chain findIf { (_x select 3) isNotEqualTo [] } == -1 },
    format ["chain: both directions better over several relays than over one, without gaps | with a chain %1, with one relay %2", _chain, _single]] call _fnc_check;

// the middle relay switched off while the chain carries a transmission: silent on both clients
if ( _needed ) then {
    {
        _x params ["_from", "_to", "_radio", "_name"];
        private _key = [_to, "listen", [_from call _fnc_speakerId, _from, _radio, TRANSMISSION]] call _fnc_send;
        uiSleep 5;
        [_mastMiddle, false] call acrex_relay_fnc_setRelayActive;
        ([_key, TRANSMISSION + 20] call _fnc_answer) params [["_first", -1], ["_best", 0], ["_last", -1]];
        ["R03", _first >= 0 && { _last > 3000 } && { _last < 7500 }, format ["chain: middle relay switched off about 5 s into a transmission, %1 | audible from %2 to %3 ms of %4, best quality %5",
            _name, _first, _last, TRANSMISSION * 1000, _best]] call _fnc_check;
        private _silent = call _fnc_ways;
        ["R03", _silent findIf { (_x select 0) > 0 } == -1, format ["chain: no contact without the middle relay, both directions | [quality, relays, first audible ms, gaps] %1", _silent]] call _fnc_check;
        [_mastMiddle, true] call acrex_relay_fnc_setRelayActive;
        uiSleep 3;
    } forEach [[_player1, _player2, _radio1, "1->2"], [_player2, _player1, _radio2, "2->1"]];
    private _again = call _fnc_ways;
    ["R03", [_again, _single] call _fnc_isBetter, format ["chain: middle relay on again, better than over one relay | [quality, relays, first audible ms, gaps] %1", _again]] call _fnc_check;
};

// the relay next to the transmitter is destroyed while the chain carries the transmission: it goes on over the others
private _key = [_player2, "listen", [_player1 call _fnc_speakerId, _player1, _radio1, TRANSMISSION]] call _fnc_send;
uiSleep 5;
_mast1 setDamage 1;
([_key, TRANSMISSION + 20] call _fnc_answer) params [["_first", -1], ["_best", 0], ["_last", -1], ["_used", ""], "", "", ["_course", []], "", "", "", "", "", "", "", ["_gaps", []]];
["R03", _first >= 0 && { _gaps isEqualTo [] } && { _used isNotEqualTo "" } && { !(_id1 in ([[_used], _used] select (_used isEqualType []))) },
    format ["chain: a relay of it destroyed during a transmission, it goes on over the others | audible from %1 to %2 ms, gaps [ms, length] %3, relays at the end %4, best quality %5, course [ms, quality, dBm, relays] %6", _first, _last, _gaps, _used, _best, _course]] call _fnc_check;

call _fnc_remove;
{ [_x, true] call acrex_relay_fnc_setRelayActive } forEach _others;
