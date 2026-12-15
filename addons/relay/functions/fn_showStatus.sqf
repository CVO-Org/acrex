#include "..\script_component.hpp"

/*
* Author: Zorn
* Action "Relay status": tells the player whether the relay is on and works, its radio and its antenna.
*
* Arguments:
* 0: Object of the relay <OBJECT>
*
* Return Value:
* Status lines, empty if the object is no relay <ARRAY of STRING>
*
* Example:
* [cursorObject] call acrex_relay_fnc_showStatus
*
* Public: No
*/

params [["_object", objNull, [objNull]]];

private _status = [_object] call FUNC(getRelayStatus);
if (count _status == 0) exitWith { [] };

private _radio = _status get "radio";
private _antenna = _status get "antenna";
private _gsa = _status get "groundSpike";

private _lines = [
    localize ([LSTRING(status_off), LSTRING(status_on)] select (_status get "active")),
    if (_radio isEqualTo "") then {
        localize LSTRING(status_noRadio)
    } else {
        format [localize LSTRING(status_radio), getText (configFile >> "CfgWeapons" >> ([_radio] call acre_api_fnc_getBaseRadio) >> "displayName")]
    },
    if (_antenna isEqualTo "") then {
        localize LSTRING(status_noAntenna)
    } else {
        private _name = if (isNull _gsa) then { getText (configFile >> "CfgAcreComponents" >> _antenna >> "name") } else { getText (configOf _gsa >> "displayName") };
        format [localize LSTRING(status_antenna), _name, _status get "height"]
    },
    localize ([LSTRING(status_notWorking), LSTRING(status_working)] select (_status get "works"))
];

// one array per line: CBA_fnc_notify takes a bare string only as the single line
(_lines apply { [_x] }) call CBA_fnc_notify;

_lines
