/*
* Author: Zorn
* The rack radios of a relay placed in the editor, by its variable name.
*
* Arguments:
* 0: Variable name of the tower <STRING>
*
* Return Value:
* Radio IDs <ARRAY>
*
* Example:
* ["relay_medium"] call mptest_fnc_rackRadiosOf;
*
* Public: No
*/

params ["_name"];

private _object = missionNamespace getVariable [_name, objNull];
private _relay = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _object } param [0, createHashMap];
if ( isNull _object || { count _relay == 0 } ) exitWith { [] };

[_relay] call mptest_fnc_rackRadios
