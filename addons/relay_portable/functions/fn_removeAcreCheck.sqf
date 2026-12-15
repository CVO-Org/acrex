#include "..\script_component.hpp"

/*
* Author: Zorn
* Removes ACRE2's own ground spike check for a case radio, on the server, where ACRE2 added one: after a mast change
* ACRE2 reconnects the radio itself (sys_gsa fnc_handleMast) and checks the distance to the radio's "object", which
* for a radio a player mounted is still that player (see acrex_relay_portable_fnc_connectServer).
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* None
*
* Example:
* [_radio] call acrex_relay_portable_fnc_removeAcreCheck
*
* Public: No
*/

params [["_radio", "", [""]]];

if (!isServer || { _radio isEqualTo "" } || { isNil "acre_sys_gsa_gsaPFH" }) exitWith {};

private _pfh = [acre_sys_gsa_gsaPFH, _radio] call CBA_fnc_hashGet;
if (isNil "_pfh") exitWith {};

[_pfh] call CBA_fnc_removePerFrameHandler;
[acre_sys_gsa_gsaPFH, _radio, nil] call CBA_fnc_hashSet;
