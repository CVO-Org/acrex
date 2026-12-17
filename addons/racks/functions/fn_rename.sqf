#include "..\script_component.hpp"

/*
* Author: Zorn
* Action "Station name": a small dialog with the name of a Radio Station Rack. OK sends it to the server, an empty name gives its
* number back.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_box] call acrex_racks_fnc_rename
*
* Public: No
*/

params ["_object"];

if !(createDialog QGVAR(rename)) exitWith {};

private _display = uiNamespace getVariable [QGVAR(renameDisplay), displayNull];
private _edit = _display displayCtrl IDC_NAME;
_edit ctrlSetText ([_object] call FUNC(getName));
ctrlSetFocus _edit;

_display setVariable [QGVAR(object), _object];
_display displayAddEventHandler ["Unload", {
    params ["_display", "_exitCode"];
    // 1: OK, also with Enter
    if (_exitCode != 1) exitWith {};
    [QGVAR(rename), [ACE_player, _display getVariable [QGVAR(object), objNull], ctrlText (_display displayCtrl IDC_NAME)]] call CBA_fnc_serverEvent;
}];
