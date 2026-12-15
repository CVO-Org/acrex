/*
* Author: Zorn
* Whether a player stands at a test point.
*
* Arguments:
* 0: Key of the point <STRING>
*
* Return Value:
* Someone is there <BOOL>
*
* Example:
* "medium_a" call mptest_fnc_someoneAt;
*
* Public: No
*/

params ["_key"];

private _position = _key call mptest_fnc_point;
_position isNotEqualTo [0, 0, 0] && { ([] call CBA_fnc_players) findIf { _x distance2D _position < 30 } != -1 }
