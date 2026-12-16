#include "..\script_component.hpp"

/*
* Author: Zorn
* Children of the action "Racks" of a relay case: ACRE2's own rack actions (sys_rack fnc_rackListChildrenActions), but
* "Unmount radio" asks the server (acrex_relay_portable_fnc_takeRadio). ACRE2 takes the radio out on the player's machine
* without asking: two players at the same moment both got one.
* ACRE2 doesn't add its action to the case classes (XEH_preInit), this one stands in its place.
*
* Arguments:
* 0: Relay case <OBJECT>
* 1: Unit <OBJECT>
*
* Return Value:
* ACE child actions <ARRAY>
*
* Example:
* [_case, player] call acrex_relay_portable_fnc_rackActions
*
* Public: No
*/

params ["_case", "_unit"];

// parts of an ACE action (ace_interact_menu_fnc_createAction): 0 name, 3 statement, 5 children, 6 arguments
private _racks = [_case] call acre_sys_rack_fnc_getVehicleRacks;
private _actions = [_case, _unit, []] call acre_sys_rack_fnc_rackListChildrenActions;

{
    private _rackAction = _x select 0;
    // a rack's action has the rack ID as its name; "use all" and "stop using all" stay as they are
    if !((_rackAction select 0) in _racks) then { continue };
    _rackAction set [5, {
        private _children = _this call acre_sys_rack_fnc_rackChildrenActions;
        {
            private _radioAction = _x select 0;
            if ((_radioAction select 0) != "acre_sys_rack_mountedRadio") then { continue };
            _radioAction set [5, {
                params ["_case", "", "_args"];
                _args params ["_rack", "_radio"];
                if !([_rack] call acre_sys_rack_fnc_isRadioRemovable) exitWith { [] };
                private _action = [
                    "acre_sys_rack_unmount",
                    localize "STR_ACRE_sys_rack_unmountRadio",
                    "\idi\acre\addons\ace_interact\data\icons\connector4_slash.paa",
                    {
                        params ["_case", "_unit", "_args"];
                        ([_unit, _case] + _args) call FUNC(takeRadio);
                    },
                    { true },
                    {},
                    [_rack, _radio]
                ] call ace_interact_menu_fnc_createAction;
                [[_action, [], _case]]
            }];
        } forEach _children;
        _children
    }];
} forEach _actions;

_actions
