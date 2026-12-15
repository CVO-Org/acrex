#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns which other relays a relay is connected to, with the signal strength in both directions. For relay chains: empty
* while the setting "Relays per transmission" is 1.
* The values are for the frequency the relay's radio is set to; without a radio, for the one a radio of this player is set to.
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

// the frequency
private _frequency = 0;
private _ownRadio = ([_relay] call FUNC(getRelayRadios)) param [0, ""];
{
    if (_x isEqualTo "") then { continue };
    private _channel = [_x, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
    if (isNil "_channel") then { continue };
    private _own = _channel getVariable ["frequencyTX", 0];
    // the map is for the long range: not the AN/PRC-343 a player has as well
    if (_own > 0 && { _own <= LINK_PREPARE_MAX || { _x isEqualTo _ownRadio } }) then { _frequency = _own; break };
} forEach ([_ownRadio] + ([] call acre_api_fnc_getCurrentRadioList));
if (_frequency <= 0) then { _frequency = LINK_DEFAULT_FREQUENCY };
[_frequency] call FUNC(requestLinks);

if (isNil { [_relay, _frequency, "", ""] call FUNC(getForwardRadio) }) exitWith { [[], false] };

// a direction without contact counts as no signal. A relay without a radio: what the weakest radio could still receive
private _fnc_heard = {
    params ["_dBm", "_radio"];
    private _contact = if (_radio isEqualTo "") then { _dBm >= LEG_DEAD } else { [_dBm, _radio] call FUNC(dbmToPx) > 0 };
    [SIGNAL_NONE, _dBm] select _contact
};

private _pending = false;
private _found = [];
{
    private _radio = [_x, _frequency, "", ""] call FUNC(getForwardRadio);
    if (_x get "id" == _id || { isNil "_radio" }) then { continue };

    private _to = [_id, _x get "id", _frequency] call FUNC(getLink);
    private _from = [_x get "id", _id, _frequency] call FUNC(getLink);
    if (SIGNAL_PENDING in [_to, _from]) then { _pending = true; continue };
    // no contact by the fast model only, the real one hasn't been asked yet
    if ([[_id, _x get "id", _frequency], [_x get "id", _id, _frequency]] findIf { (GVAR(links) getOrDefault [_x, []]) param [2, false] } > -1) then { _pending = true };

    _to = [_to, _radio] call _fnc_heard;
    _from = [_from, _ownRadio] call _fnc_heard;
    if (_to max _from == SIGNAL_NONE) then { continue };
    _found pushBack [_to max _from, _forEachIndex, [_x get "object", [_x] call FUNC(getRelayName), _to, _from]];
} forEach _relays;
_found sort false;

[_found apply { _x select 2 }, _pending]
