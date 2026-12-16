#include "..\script_component.hpp"

/*
* Author: Zorn
* Opens the window in which Zeus edits a Radio Station Rack (acrex_racks_fnc_moduleEdit). With several slots the first line picks the slot.
* OK sends the changes to the server. Nothing is sent when nothing has changed, or with Cancel.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Opened <BOOL>
*
* Example:
* [_box] call acrex_racks_fnc_openEdit
*
* Public: No
*/

params ["_object"];

if !([_object] call FUNC(isRack) && { createDialog QGVAR(edit) }) exitWith { false };

private _display = uiNamespace getVariable [QGVAR(editDisplay), displayNull];
private _lines = [_object] call FUNC(getEditLines);
private _slots = count (_object getVariable [QGVAR(slots), []]);

private _fnc_label = {
    params ["_text", "_y"];
    private _label = _display ctrlCreate ["RscText", -1];
    _label ctrlSetPosition [EDIT_X + 0.01, _y, 0.2, EDIT_ROW - 0.01];
    _label ctrlCommit 0;
    _label ctrlSetText _text;
    _label
};
private _fnc_place = {
    params ["_control", "_y"];
    _control ctrlSetPosition [EDIT_X + 0.22, _y, EDIT_W - 0.23, EDIT_ROW - 0.01];
    _control ctrlCommit 0;
};

// the lines of all slots are made, in the same place, and one slot is shown: so what has been set in the others stays
private _perSlot = { (_x select 1) == 0 } count _lines;
private _hidden = _perSlot * (_slots - 1);
private _rows = count _lines - _hidden + parseNumber (_slots > 1);
private _top = 0.5 - (_rows * EDIT_ROW + 0.11) / 2;
(_display displayCtrl IDC_EDIT_TITLE) ctrlSetText format ["%1: %2", localize LSTRING(edit), [_object] call FUNC(getName)];
{
    _x params ["_idc", "_place"];
    private _control = _display displayCtrl _idc;
    _control ctrlSetPosition _place;
    _control ctrlCommit 0;
} forEach [
    [IDC_EDIT_TITLE, [EDIT_X, _top, EDIT_W, 0.045]],
    [IDC_EDIT_BACKGROUND, [EDIT_X, _top + 0.05, EDIT_W, _rows * EDIT_ROW + 0.01]],
    [1, [EDIT_X + EDIT_W - 0.12, _top + 0.065 + _rows * EDIT_ROW, 0.12, 0.045]],   // OK
    [2, [EDIT_X, _top + 0.065 + _rows * EDIT_ROW, 0.12, 0.045]]                    // Cancel
];

private _first = _top + 0.06;
if (_slots > 1) then {
    [localize LSTRING(edit_slot), _first] call _fnc_label;
    private _pick = _display ctrlCreate ["RscCombo", IDC_EDIT_SLOT];
    [_pick, _first] call _fnc_place;
    for "_i" from 1 to _slots do { _pick lbAdd format [localize LSTRING(slot), _i] };
    _pick ctrlAddEventHandler ["LBSelChanged", {
        params ["_pick", "_slot"];
        {
            private _show = _forEachIndex == _slot;
            { _x ctrlShow _show } forEach _x;
        } forEach ((ctrlParent _pick) getVariable QGVAR(slotControls));
    }];
    _first = _first + EDIT_ROW;
};

private _controls = [];
private _slotControls = [];
for "_i" from 1 to _slots do { _slotControls pushBack [] };
{
    _x params ["", "_slot", "_text", "_options", "_value"];
    private _row = _forEachIndex - ([_hidden, _perSlot * _slot] select (_slot >= 0));
    private _y = _first + EDIT_ROW * _row;

    private _label = [_text, _y] call _fnc_label;
    private _control = _display ctrlCreate [["RscCombo", "RscEdit"] select (_options isEqualTo []), -1];
    [_control, _y] call _fnc_place;
    if (_options isEqualTo []) then {
        _control ctrlSetText _value;
    } else {
        { _control lbAdd (_x select 1) } forEach _options;
        _control lbSetCurSel (_options findIf { (_x select 0) isEqualTo _value });
    };
    _controls pushBack _control;
    if (_slot >= 0) then { (_slotControls select _slot) append [_label, _control] };
} forEach _lines;

_display setVariable [QGVAR(object), _object];
_display setVariable [QGVAR(lines), _lines];
_display setVariable [QGVAR(controls), _controls];
_display setVariable [QGVAR(slotControls), _slotControls];
if (_slots > 1) then { (_display displayCtrl IDC_EDIT_SLOT) lbSetCurSel 0 };

_display displayAddEventHandler ["Unload", {
    params ["_display", "_exitCode"];
    // 1: OK, also with Enter
    if (_exitCode != 1) exitWith {};
    private _lines = _display getVariable QGVAR(lines);
    private _values = [];
    {
        (_lines select _forEachIndex) params ["", "", "", "_options", "_shown"];
        _values pushBack (if (_options isEqualTo []) then {
            ctrlText _x
        } else {
            private _picked = lbCurSel _x;
            if (_picked < 0) then { _shown } else { (_options select _picked) select 0 }
        });
    } forEach (_display getVariable QGVAR(controls));
    private _changes = [_lines, _values] call FUNC(getEditChanges);
    if (_changes isNotEqualTo []) then { [QGVAR(edit), [player, _display getVariable QGVAR(object), _changes]] call CBA_fnc_serverEvent };
}];

true
