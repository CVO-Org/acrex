#include "..\script_component.hpp"

/*
* Author: Zorn
* Case action "Relay status": shows whether the relay is on and works, its radio and its antenna.
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* Status lines <ARRAY of STRING>
*
* Example:
* [_case] call acrex_relay_portable_fnc_showStatus
*
* Public: No
*/

params [["_case", objNull, [objNull]]];

private _relay = (call EFUNC(relay,getRelays)) select { (_x get "object") isEqualTo _case } param [0, createHashMap];
private _radio = ([_case] call FUNC(getCaseRadio)) param [0, ""];
private _gsa = [_case, _radio] call FUNC(getCaseGroundSpike);

private _lines = [];
_lines pushBack localize ([LSTRING(status_off), LSTRING(status_on)] select ([_case] call EFUNC(relay,isRelayActive)));
_lines pushBack (if (_radio isEqualTo "") then {
    localize LSTRING(status_noRadio)
} else {
    format [localize LSTRING(status_radio), getText (configFile >> "CfgWeapons" >> ([_radio] call acre_api_fnc_getBaseRadio) >> "displayName")]
});
_lines pushBack (if (isNull _gsa) then {
    localize LSTRING(status_noAntenna)
} else {
    private _antenna = getText (configOf _gsa >> "AcreComponents" >> "componentName");
    format [localize LSTRING(status_antenna), getText (configOf _gsa >> "displayName"), getNumber (configFile >> "CfgAcreComponents" >> _antenna >> "height")]
});
private _works = _relay isNotEqualTo createHashMap && { [_relay, "", ""] call EFUNC(relay,isRelayUsable) };
_lines pushBack localize ([LSTRING(status_notWorking), LSTRING(status_working)] select _works);

// one array per line: CBA_fnc_notify takes a bare string only as the single line
(_lines apply { [_x] }) call CBA_fnc_notify;

_lines
