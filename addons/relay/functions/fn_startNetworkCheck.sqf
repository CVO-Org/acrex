#include "..\script_component.hpp"

/*
* Author: Zorn
* Prepares a check of which relays a Radio Station Rack reaches: for each mounted radio that is on, the sections from it to every relay
* that forwards its frequency, and back. Or the same for the radio a player has in use. acrex_relay_fnc_runNetworkCheck then asks ACRE2 for them. The mode of the radio doesn't matter.
*
* Arguments:
* 0: Radio Station Rack, or the player of this machine <OBJECT>
*
* Return Value:
* Check <HASHMAP>:
*   "object"
*   "radios"   - [[radio, frequency, relays [[ID, radio that forwards], ...], power of the radio in mW], ...] <ARRAY>
*   "legs"     - [[number in "radios", relay ID, "out" or "in", arguments for acrex_relay_fnc_calcLeg, stage, sent, dBm], ...] <ARRAY>
*   "until"    - when it gives up (diag_tickTime) <NUMBER>
*   "done"     - everything is answered, or it has given up <BOOL>
*
* Example:
* [_case] call acrex_relay_fnc_startNetworkCheck
*
* Public: No
*/

params ["_object"];

private _own = [_object] call EFUNC(racks,getRadios);
private _radios = [];
private _legs = [];
GVAR(networkChecks) = GVAR(networkChecks) + 1;
// the fast model first: what it finds no contact for comes last, as that can take ACRE2 seconds
private _stage = STAGE_REAL;
if (acre_sys_signal_signalModel == MULTIPATH_MODEL) then { _stage = STAGE_ESTIMATE };
{
    _x params ["_radio", "_antenna", "_tip", "_dir"];
    if !([_radio] call FUNC(isRadioOn)) then { continue };
    private _frequency = [_radio] call FUNC(getRadioFrequency);
    if (_frequency <= 0) then { continue };

    private _index = count _radios;
    private _channel = [_radio, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
    private _power = _channel getVariable ["power", 0];
    private _relays = [];
    {
        private _relay = _x;
        // not itself, whatever the mode of its slots
        if ((_relay get "object") isEqualTo _object) then { continue };
        private _forwards = [_relay, _frequency, "", ""] call FUNC(getForwardRadio);
        if (isNil "_forwards") then { continue };
        ([_relay, _forwards] call FUNC(getRelayAntenna)) params ["_relayTip", "_relayDir", "_relayAntenna"];
        if (_tip distance _relayTip > MAX_LEG_DISTANCE) then { continue };

        private _id = _relay get "id";
        _relays pushBack [_id, _forwards];
        private _leg = format ["acrex_relay_check_%1_%2_%3", GVAR(networkChecks), _index, _id];
        _legs pushBack [_index, _id, "out", [_leg + "_out", _tip, _dir, _antenna, _relayTip, _relayDir, _relayAntenna, _frequency, _power], _stage, false, SIGNAL_PENDING];
        _legs pushBack [_index, _id, "in", [_leg + "_in", _relayTip, _relayDir, _relayAntenna, _tip, _dir, _antenna, _frequency, [_relay, _forwards] call FUNC(getRelayPower)], _stage, false, SIGNAL_PENDING];
    } forEach (call FUNC(getRelays));
    _radios pushBack [_radio, _frequency, _relays, _power];
    // the sections between the relays, for the chains
    if (CHAINS_ON) then { [_frequency] call FUNC(requestLinks) };
} forEach ([_object] call FUNC(getCheckRadios));

createHashMapFromArray [
    ["object", _object],
    ["own", _own],
    ["radios", _radios],
    ["legs", _legs],
    ["until", diag_tickTime + NETWORK_CHECK_TIME],
    ["done", false]
]
