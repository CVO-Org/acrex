#include "..\script_component.hpp"

/*
* Author: Zorn
* Adds the empty racks to a relay case (server): one per radio type (CASE_RACKS), reached from outside, the radio
* removable. ACRE2's own rack actions (Racks > Rack > Mount radio) only offer a radio its rack takes.
* The racks themselves: acrex_relay_fnc_addRacks.
* 3DEN attributes of the case: "Radio at start" (acrex_relay_portable_radio) mounts that radio in its rack, on the
* channel "Channel at start" (acrex_relay_portable_channel), "Connect
* ground spike at start" (acrex_relay_portable_connectAtStart) then connects it to the nearest free ground spike,
* "Radio preset" (acrex_relay_preset) is the ACRE2 preset of the racks.
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_relay_portable_fnc_addRacks
*
* Public: No
*/

params ["_case"];

if !(isServer) exitWith {};

private _startRadio = _case getVariable [QGVAR(radio), ""];
// a case for one kind of radio has only that rack
private _only = getText (configOf _case >> QGVAR(radioClass));
private _kinds = CASE_RACKS select { _only isEqualTo "" || { (_x select 1) == _only } };
if (_startRadio isNotEqualTo "" && { _kinds findIf { (_x select 1) == _startRadio } == -1 }) then {
    WARNING_2("relay case %1: radio at start %2 does not fit in",_case,_startRadio);
    _startRadio = "";
};

private _racks = _kinds apply {
    _x params ["_rackClass", "_radioClass"];
    [
        _rackClass,
        ["", _radioClass] select (_radioClass == _startRadio),
        format [localize LSTRING(rackName), getText (configFile >> "CfgWeapons" >> _radioClass >> "displayName")]
    ]
};

// set by a player's machine once the radio is there (acrex_relay_fnc_setRackChannels)
if (_startRadio isNotEqualTo "") then {
    private _channel = 1 max round (_case getVariable [QGVAR(channel), 1]);
    _case setVariable [QEGVAR(relay,channels), (_kinds select { (_x select 1) == _startRadio }) apply { [_x select 0, _x select 1, _channel] }, true];
};

[_case, _racks, localize LSTRING(rackShortName), true, _case getVariable [QEGVAR(relay,preset), ""], {
    if (_this getVariable [QGVAR(radio), ""] isEqualTo "" || { !(_this getVariable [QGVAR(connectAtStart), false]) }) exitWith {};

    // the radio gets its ID and its first states from ACRE2 a few seconds later
    [{ isNull _this || { [([_this] call FUNC(getCaseRadio)) param [0, ""]] call FUNC(isRadioReady) } }, {
        if (isNull _this) exitWith {};
        private _gsa = [_this, ([_this] call FUNC(getCaseRadio)) select 0] call FUNC(findGroundSpike);
        if (isNull _gsa) exitWith { WARNING_1("relay case %1: no free ground spike within reach to connect at start",_this); };
        [_this, _gsa] call FUNC(connectServer);
    }, _this, 60, {
        WARNING_1("relay case %1: radio at start not ready after 60 s",_this);
    }] call CBA_fnc_waitUntilAndExecute;
}] call EFUNC(relay,addRacks);
