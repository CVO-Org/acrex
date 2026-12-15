/*
* Author: Zorn
* A short description of a relay for the log: id, class and 3DEN name.
*
* Arguments:
* 0: Relay <HASHMAP>
*
* Return Value:
* Text <STRING>
*
* Example:
* [_relay] call mptest_fnc_relayText; // "id 0 acrex_relay_medium 'relay_medium'"
*
* Public: No
*/

params ["_relay"];

private _object = _relay getOrDefault ["object", objNull];
format ["id %1 %2 '%3'", _relay getOrDefault ["id", -1], typeOf _object, vehicleVarName _object]
