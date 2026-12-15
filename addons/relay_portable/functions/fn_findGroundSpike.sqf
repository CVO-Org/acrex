#include "..\script_component.hpp"

/*
* Author: Zorn
* Finds the nearest ACRE2 ground spike (with or without mast) a relay case can connect its radio to:
* within CONNECT_DISTANCE, not connected to another radio, and made for the radio (CfgAcreComponents compatibleRadios).
*
* Arguments:
* 0: Relay case <OBJECT>
* 1: Radio ID <STRING>
* 2: All of them, nearest first, instead of the nearest <BOOL> (default: false)
*
* Return Value:
* Ground spike, objNull when none is free <OBJECT>; with 2: ground spikes <ARRAY of OBJECT>
*
* Example:
* [_case, _radio] call acrex_relay_portable_fnc_findGroundSpike
*
* Public: No
*/

params [["_case", objNull, [objNull]], ["_radio", "", [""]], ["_all", false, [false]]];

if (isNull _case || { _radio isEqualTo "" }) exitWith { [objNull, []] select _all };

// nearestObjects sorts by distance
private _free = (nearestObjects [_case, ["vhf30108Item", "vhf30108spike"], CONNECT_DISTANCE]) select {
    alive _x
    && { (_x getVariable ["acre_sys_gsa_connectedRadio", ""]) isEqualTo "" }
    && { [_x, _radio] call acre_sys_gsa_fnc_isRadioCompatible }
};

[_free param [0, objNull], _free] select _all
