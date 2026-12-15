/*
* Author: Zorn
* Whether this player stands at the terminal of a relay.
*
* Arguments:
* 0: Variable name of the tower <STRING>
* 1: Distance in m <NUMBER>
*
* Return Value:
* At the terminal <BOOL>
*
* Example:
* ["relay_medium", 12] call mptest_fnc_atTerminal;
*
* Public: No
*/

params ["_name", "_distance"];

private _terminal = (missionNamespace getVariable [_name, objNull]) getVariable ["acrex_relay_rackObject", objNull];
!isNull _terminal && { player distance _terminal < _distance }
