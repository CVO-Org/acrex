#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns which other relays a relay is connected to, with the signal strength in both directions. For relay chains: empty
* while the setting "Relays per transmission" is 1.
* Each pair of relays is looked at on one frequency both forward: in mode "tuned" the first one the relay is set to that
* the other one forwards as well; otherwise the one its radio is set to (without a radio: a radio of this player), or
* the one the other relay is tuned to. Relays without a common frequency aren't connected.
* Runs on a player's machine only. The first call for a frequency starts the calculation: call it again until the second value is false.
*
* Arguments:
* 0: Object of the relay <OBJECT>
*
* Return Value:
* [
*   [[object of the other relay, its name, dBm from this relay to it, dBm from it to this relay], ...], strongest first,
*     -999 for a direction without contact <ARRAY>
*   some values are still being calculated <BOOL>
* ] <ARRAY>
*
* Example:
* [cursorObject] call acrex_relay_fnc_getConnections
*
* Public: Yes
*/

params [ ["_object", objNull, [objNull]] ];

if !(hasInterface && { CHAINS_ON }) exitWith { [[], false] };

private _relays = call FUNC(getRelays);
private _index = _relays findIf { (_x get "object") isEqualTo _object };
if (isNull _object || { _index == -1 }) exitWith { [[], false] };
private _relay = _relays select _index;
private _id = _relay get "id";

// the frequency: its own radio's, or one of this player's
private _base = 0;
private _ownRadio = ([_relay] call FUNC(getForwardRadios)) param [0, ""];
{
    if (_x isEqualTo "") then { continue };
    private _channel = [_x, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
    if (isNil "_channel") then { continue };
    private _own = _channel getVariable ["frequencyTX", 0];
    // the map is for the long range: not the AN/PRC-343 a player has as well
    if (_own > 0 && { _own <= LINK_PREPARE_MAX || { _x isEqualTo _ownRadio } }) then { _base = _own; break };
} forEach ([_ownRadio] + ([] call acre_api_fnc_getCurrentRadioList));
if (_base <= 0) then { _base = LINK_DEFAULT_FREQUENCY };

// the frequencies a relay is set to, [] in mode "simple"
private _fnc_tuned = {
    params ["_relay"];
    if ((_relay getOrDefault ["mode", MODE_SIMPLE]) isNotEqualTo MODE_TUNED) exitWith { [] };
    ([_relay] call FUNC(getForwarded)) apply { _x select 0 }
};
private _isTuned = (_relay getOrDefault ["mode", MODE_SIMPLE]) isEqualTo MODE_TUNED;
private _ownFrequencies = if (_isTuned) then { [_relay] call _fnc_tuned } else { [_base] };
_ownFrequencies = _ownFrequencies select { !isNil { [_relay, _x, "", ""] call FUNC(getForwardRadio) } };
{ [_x] call FUNC(requestLinks) } forEach _ownFrequencies;

// a direction without contact counts as no signal. A relay without a radio: what the weakest radio could still receive
private _fnc_heard = {
    params ["_dBm", "_radio"];
    private _contact = if (_radio isEqualTo "") then { _dBm >= LEG_DEAD } else { [_dBm, _radio] call FUNC(dbmToPx) > 0 };
    [SIGNAL_NONE, _dBm] select _contact
};

private _pending = false;
private _found = [];
{
    private _other = _x;
    if (_other get "id" == _id) then { continue };
    private _frequencies = if (_isTuned) then { _ownFrequencies } else { _ownFrequencies + ([_other] call _fnc_tuned) };
    private _common = _frequencies findIf {
        !isNil { [_other, _x, "", ""] call FUNC(getForwardRadio) } && { !isNil { [_relay, _x, "", ""] call FUNC(getForwardRadio) } }
    };
    if (_common == -1) then { continue };
    private _frequency = _frequencies select _common;
    if !(_frequency in _ownFrequencies) then { [_frequency] call FUNC(requestLinks) };
    private _radio = [_other, _frequency, "", ""] call FUNC(getForwardRadio);
    private _thisRadio = [_relay, _frequency, "", ""] call FUNC(getForwardRadio);

    private _to = [_id, _x get "id", _frequency] call FUNC(getLink);
    private _from = [_x get "id", _id, _frequency] call FUNC(getLink);
    if (SIGNAL_PENDING in [_to, _from]) then { _pending = true; continue };
    // no contact by the fast model only, the real one hasn't been asked yet
    if ([[_id, _x get "id", _frequency], [_x get "id", _id, _frequency]] findIf { (GVAR(links) getOrDefault [_x, []]) param [2, false] } > -1) then { _pending = true };

    _to = [_to, _radio] call _fnc_heard;
    _from = [_from, _thisRadio] call _fnc_heard;
    if (_to max _from == SIGNAL_NONE) then { continue };
    _found pushBack [_to max _from, _forEachIndex, [_x get "object", [_x] call FUNC(getRelayName), _to, _from]];
} forEach _relays;
_found sort false;

[_found apply { _x select 2 }, _pending]
