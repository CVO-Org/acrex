#include "..\script_component.hpp"

/*
* Author: Zorn
* ACRE2 marks a ground spike with the one radio that is connected to it, so that nobody else can use it. With Radio Station Racks it is
* the first radio of the first rack that has one, and goes to the next when that one is taken out. Without a radio there is no mark:
* ACRE2 would take any other text for a radio ID. Server only.
*
* Arguments:
* 0: Antenna <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_groundSpike] call acrex_racks_fnc_updateMark
*
* Public: No
*/

params ["_antenna"];

private _mark = "";
{
    private _radios = _x getVariable [QGVAR(antennaRadios), []];
    if (_radios isNotEqualTo []) exitWith { _mark = _radios select 0 };
} forEach ((_antenna getVariable [QGVAR(connectedRacks), []]) select { !isNull _x });

if ((_antenna getVariable ["acre_sys_gsa_connectedRadio", ""]) isNotEqualTo _mark) then { _antenna setVariable ["acre_sys_gsa_connectedRadio", _mark, true] };
