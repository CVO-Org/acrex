/*
* Author: Zorn
* Moves the player to a test position (mptest_points, published by the server's survey).
*
* Arguments:
* 0: Key of the position, e.g. "medium_a" <STRING>
*
* Return Value:
* Moved <BOOL>
*
* Example:
* ["medium_a"] call mptest_fnc_teleport;
*
* Public: No
*/

params [ ["_key", "", [""]] ];

private _points = missionNamespace getVariable ["mptest_points", []];
private _index = _points findIf { (_x select 0) isEqualTo _key };
if ( _index == -1 ) exitWith {
    systemChat format ["MP-Test: Position '%1' unbekannt (Server-Vermessung noch nicht fertig?)", _key];
    false
};

(_points select _index) params ["", "_label", "_pos"];
if ( vehicle player isNotEqualTo player ) then { moveOut player };

// a few metres apart, so several players don't stand inside each other
private _target = _pos vectorAdd [random 4 - 2, random 4 - 2, 0];
_target set [2, 0];
player setPosATL _target;

["NAV", "INFO", format ["teleport | %1 -> %2 %3", name player, _label, _target apply { round _x }]] call mptest_fnc_log;
systemChat format ["MP-Test: %1", localize format ["STR_mptest_go_%1", _key]];
true
