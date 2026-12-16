#include "..\script_component.hpp"

/*
* Author: Zorn
* Actions of one slot of a Radio Station Rack (acrex_racks_fnc_rackActions).
*
* Arguments:
* 0: Object <OBJECT>
* 1: Unit <OBJECT>
* 2: Slot, from 0 <NUMBER>
*
* Return Value:
* ACE child actions <ARRAY>
*
* Example:
* [_box, player, 0] call acrex_racks_fnc_slotActions
*
* Public: No
*/

params ["_object", "_unit", "_slot"];

((_object getVariable [QGVAR(slots), []]) param [_slot, ["", "", -1]]) params ["_mounted", "_rack", "_state"];

if (_state == STATE_EMPTY) exitWith {
    private _radios = ([] call acre_api_fnc_getCurrentRadioList) select { [_unit, _x] call FUNC(hasRadio) && { [_object, _x] call FUNC(isRadioAllowed) } };
    _radios apply {
        private _action = [
            _x,
            format [localize LSTRING(mount), [_x] call acre_sys_core_fnc_getDescriptiveName],
            getText (configFile >> "CfgWeapons" >> ([_x] call FUNC(getRadioClass)) >> "picture"),
            {
                params ["_object", "_unit", "_args"];
                ([_unit, _object] + _args) call FUNC(mountRadio);
            },
            { true },
            {},
            [_slot, _x]
        ] call ace_interact_menu_fnc_createAction;
        [_action, [], _object]
    }
};

// being mounted or taken out, or this machine doesn't know the radio in the rack yet
if (_state != STATE_MOUNTED || { ([_rack] call acre_sys_rack_fnc_getMountedRadio) == "" }) exitWith { [] };

// parts of an ACE action (ace_interact_menu_fnc_createAction): 0 name, 5 children, 6 arguments
private _actions = [_object, _unit, [_rack]] call acre_sys_rack_fnc_rackChildrenActions;
{
    private _action = _x select 0;
    if ((_action select 0) != "acre_sys_rack_mountedRadio") then { continue };
    // ACRE2 has [rack ID, radio ID] here; its statement opens the radio with the second one
    _action set [6, [_slot, _mounted]];
    _action set [5, {
        params ["_object", "", "_args"];
        private _unmount = [
            "acre_sys_rack_unmount",
            localize "STR_ACRE_sys_rack_unmountRadio",
            "\idi\acre\addons\ace_interact\data\icons\connector4_slash.paa",
            {
                params ["_object", "_unit", "_args"];
                ([_unit, _object] + _args) call FUNC(takeRadio);
            },
            { true },
            {},
            _args
        ] call ace_interact_menu_fnc_createAction;
        [[_unmount, [], _object]]
    }];
} forEach _actions;

private _inRelayMode = ([_object, _slot] call FUNC(getMode)) isEqualTo MODE_RELAY;
// nobody talks over it: opened it can be, for the channel
if (_inRelayMode) then { _actions = _actions select { !(((_x select 0) select 0) in ["acre_sys_rack_useMountedRadio", "acre_sys_rack_stopUsingMountedRadio"]) } };

// the other mode, if this housing has two and the radio can relay
if (count ([_object] call FUNC(getModes)) > 1 && { [_mounted] call FUNC(canRelay) }) then {
    private _relay = _inRelayMode;
    private _switch = [
        QGVAR(switchMode),
        localize ([LSTRING(toRelay), LSTRING(toOperator)] select _relay),
        "",
        {
            params ["_object", "_unit", "_args"];
            [QGVAR(switchMode), [_unit, _object] + _args] call CBA_fnc_serverEvent;
        },
        { true },
        {},
        [_slot, [MODE_RELAY, MODE_OPERATOR] select _relay]
    ] call ace_interact_menu_fnc_createAction;
    _actions pushBack [_switch, [], _object];
};

// the built-in speaker, off in Relay Mode
([_object, _slot] call FUNC(getSpeaker)) params ["_on", "_volume"];
if (!isNil "_on" && { !_inRelayMode }) then {
    private _toggle = [
        QGVAR(speaker),
        localize ([LSTRING(speakerOn), LSTRING(speakerOff)] select _on),
        "\a3\ui_f\data\igui\rscingameui\rscdisplaychannel\mutevon_ca.paa",
        {
            params ["_object", "_unit", "_args"];
            [QGVAR(speakerRequest), [_unit, _object] + _args] call CBA_fnc_serverEvent;
        },
        { true },
        {},
        [_slot, !_on]
    ] call ace_interact_menu_fnc_createAction;
    _actions pushBack [_toggle, [], _object];

    private _steps = [
        QGVAR(speakerVolume),
        format ["%1: %2 %3", localize LSTRING(speakerVolume), round (100 * _volume), "%"],
        "",
        {},
        { true },
        {
            params ["_object", "", "_args"];
            SPEAKER_STEPS apply {
                private _step = [
                    format [QGVAR(speakerVolume_%1), round (100 * _x)],
                    format ["%1 %2", round (100 * _x), "%"],
                    "",
                    {
                        params ["_object", "_unit", "_args"];
                        [QGVAR(speakerRequest), [_unit, _object] + _args] call CBA_fnc_serverEvent;
                    },
                    { true },
                    {},
                    [_args, _x]
                ] call ace_interact_menu_fnc_createAction;
                [_step, [], _object]
            }
        },
        _slot
    ] call ace_interact_menu_fnc_createAction;
    _actions pushBack [_steps, [], _object];
};

_actions
