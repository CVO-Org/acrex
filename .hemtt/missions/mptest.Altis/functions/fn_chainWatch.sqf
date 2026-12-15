/*
* Author: Zorn
* Measures on a client how long its map of the relays takes after joining (relay chains). Starts with the mission and waits
* until every link between the relays that work has its value; mptest_chainMap then has the result.
* [map ready, seconds since the mission started here, seconds since ACRE2 had loaded the terrain, links, frequencies, requests]
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] spawn mptest_fnc_chainWatch
*
* Public: No
*/

if ( !hasInterface || { !canSuspend } ) exitWith {};

private _start = diag_tickTime;
private _loaded = -1;
mptest_chainMap = [false, -1, -1, 0, 0, 0];
waitUntil {
    uiSleep 0.05;
    if ( _loaded < 0 && { missionNamespace getVariable ["ACRE_MAP_LOADED", false] } && { missionNamespace getVariable ["ACRE_DATA_SYNCED", false] } ) then { _loaded = diag_tickTime };
    // the relays that forward a frequency right now, with the links between all of them
    private _working = { [_x, "", ""] call acrex_relay_fnc_isRelayUsable } count (call acrex_relay_fnc_getRelays);
    private _ready = _loaded > 0 && { _working > 1 } && { count acrex_relay_linkFrequencies > 0 }
        && { count acrex_relay_links >= _working * (_working - 1) * count acrex_relay_linkFrequencies }
        && { acrex_relay_linkQueue isEqualTo [] } && { acrex_relay_linkOpen isEqualTo [] };
    _ready || { diag_tickTime - _start > 600 }
};
private _time = diag_tickTime;
if ( _loaded < 0 || { _time - _start > 600 } ) exitWith {};
mptest_chainMap = [true, (round (10 * (_time - _start))) / 10, (round (10 * (_time - _loaded))) / 10, count acrex_relay_links, count acrex_relay_linkFrequencies, acrex_relay_linkRequests];
