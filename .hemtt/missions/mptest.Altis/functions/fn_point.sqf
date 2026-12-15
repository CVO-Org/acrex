/*
* Author: Zorn
* The position of a test point (mptest_points).
*
* Arguments:
* 0: Key of the point <STRING>
*
* Return Value:
* Position ATL, [0, 0, 0] while unknown <ARRAY>
*
* Example:
* "medium_a" call mptest_fnc_point;
*
* Public: No
*/

params ["_key"];

private _points = missionNamespace getVariable ["mptest_points", []];
(_points param [_points findIf { (_x select 0) isEqualTo _key }, []]) param [2, [0, 0, 0]]
