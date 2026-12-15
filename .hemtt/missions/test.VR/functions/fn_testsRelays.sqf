/*
* Author: Zorn
* The relay tests: placing a tower in Zeus, finding and using its terminal, destroying it. What the relay does to the signal
* is in autotest.VR and in the multiplayer test.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* call mptest_fnc_testsRelays;
*
* Public: No
*/

#define GROUP "STR_mptest_group_relays"

// only with a build that has the addon
if ( isNil "acrex_relay_fnc_getRelays" ) exitWith { [] };

// distance from the player to the terminal of a tower of the scene
mptest_terminalDistance = {
    params ["_index"];
    private _terminal = (mptest_sceneObjects param [_index, objNull]) getVariable ["acrex_relay_rackObject", objNull];
    if ( isNull _terminal ) then { 1e6 } else { player distance _terminal }
};
// the radio of the scene's first tower is on (1) or off (0)
mptest_radioIs = {
    params ["_state"];
    private _radio = (mptest_sceneObjects param [0, objNull]) call mptest_fnc_towerRadio;
    _radio isNotEqualTo "" && { ([_radio, "getOnOffState"] call acre_sys_data_fnc_dataEvent) isEqualTo _state }
};

[
    ["Z01", GROUP, "use", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "Z01" }],
        ["STR_mptest_Z01_2", "client", { mptest_scene isEqualTo "Z01" && { !isNull findDisplay 312 } }],
        ["STR_mptest_Z01_3", "client", { mptest_scene isEqualTo "Z01" && { mptest_sceneObjects findIf { typeOf _x isEqualTo "acrex_relay_medium" } != -1 } }],
        ["STR_mptest_Z01_4", "client", { mptest_scene isEqualTo "Z01" && { isNull findDisplay 312 } }]
    ], [["easy", "PASS"], ["hard", "FAIL"], ["missing", "FAIL"]]] call mptest_fnc_newTest,

    ["Z02", GROUP, "search", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "Z02" }],
        ["STR_mptest_Z02_2", "client", { mptest_scene isEqualTo "Z02" && { ([0] call mptest_terminalDistance) < 4 } }],
        ["STR_mptest_Z02_3", "client", { mptest_scene isEqualTo "Z02" && { ([1] call mptest_terminalDistance) < 4 } }]
    ], [["yes", "PASS"], ["medium", "FAIL"], ["large", "FAIL"]]] call mptest_fnc_newTest,

    ["Z03", GROUP, "interact", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "Z03" }],
        ["STR_mptest_Z03_2", "client", { mptest_scene isEqualTo "Z03" && { [0] call mptest_radioIs } }],
        ["STR_mptest_Z03_3", "client", { mptest_scene isEqualTo "Z03" && { !isNil "mptest_relayCheck" && { !mptest_relayCheck } } }],
        ["STR_mptest_Z03_4", "client", { mptest_scene isEqualTo "Z03" && { [1] call mptest_radioIs } }],
        ["STR_mptest_Z03_5", "client", { mptest_scene isEqualTo "Z03" && { !isNil "mptest_relayCheck" && { mptest_relayCheck } } }]
    ], [["yes", "PASS"], ["unclear", "FAIL"], ["no", "FAIL"]]] call mptest_fnc_newTest,

    ["Z04", GROUP, "destroy", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "Z04" }],
        ["STR_mptest_Z04_2", "client", { mptest_scene isEqualTo "Z04" && { !alive (mptest_sceneObjects param [0, objNull]) } }],
        ["STR_mptest_Z04_3"]
    ], [["yes", "PASS"], ["left", "FAIL"], ["no", "FAIL"]]] call mptest_fnc_newTest
]
