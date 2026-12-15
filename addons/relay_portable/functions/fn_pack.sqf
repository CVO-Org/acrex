#include "..\script_component.hpp"

/*
* Author: Zorn
* Case action "Pack up relay case": after PACK_TIME seconds (ACE progress bar) the server removes the case and the
* unit gets the case item back. The radio has to be taken out first (ACRE2 rack action), so it never gets lost.
*
* Arguments:
* 0: Unit <OBJECT>
* 1: Relay case <OBJECT>
*
* Return Value:
* None
*
* Example:
* [player, _case] call acrex_relay_portable_fnc_pack
*
* Public: No
*/

params ["_unit", "_case"];

if (([_case] call FUNC(getCaseRadio)) isNotEqualTo []) exitWith {
    [localize LSTRING(removeRadioFirst)] call CBA_fnc_notify;
};

[PACK_TIME, [_unit, _case], {
    (_this select 0) params ["_unit", "_case"];
    [ QGVAR(pack), [_unit, _case] ] call CBA_fnc_serverEvent;
}, {}, localize LSTRING(packProgress), {
    (_this select 0) params ["_unit", "_case"];
    alive _case && { _unit distance _case < 5 } && { ([_case] call FUNC(getCaseRadio)) isEqualTo [] }
}] call ace_common_fnc_progressBar;
