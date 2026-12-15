/*
* Author: Zorn
* The Babel tests: speech bubbles over speakers, radio line on the left of the screen, settings.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* call mptest_fnc_testsBabel;
*
* Public: No
*/

#define BUBBLES "STR_mptest_group_bubble"
#define RADIO_LINE "STR_mptest_group_line"
#define SETTINGS "STR_mptest_group_settings"

// only with a build that has the addon
if ( isNil "acrex_babel_feedback_fnc_getIcons" ) exitWith { [] };

[
    ["V01", BUBBLES, "talk1", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "V01" }],
        ["STR_mptest_V01_2"],
        ["STR_mptest_V01_3"]
    ], [["all", "PASS"], ["far", "FAIL"], ["near", "FAIL"]]] call mptest_fnc_newTest,

    ["V02", BUBBLES, "talk2", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "V02" }],
        ["STR_mptest_V02_2"]
    ], [["yes", "PASS"], ["no", "FAIL"]]] call mptest_fnc_newTest,

    ["V03", BUBBLES, "walk", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "V03" }],
        ["STR_mptest_V03_2", "client", { mptest_scene isEqualTo "V03" && { player distance (mptest_speakers select 0) > acrex_babel_feedback_set_range } }],
        ["STR_mptest_V03_3", "client", { mptest_scene isEqualTo "V03" && { player distance (mptest_speakers select 0) < 8 } }]
    ], [["smooth", "PASS"], ["jumps", "FAIL"], ["early", "FAIL"]]] call mptest_fnc_newTest,

    ["V04", BUBBLES, "talk3", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "V04" }],
        ["STR_mptest_V04_2"]
    ], [["yes", "PASS"], ["no", "FAIL"]]] call mptest_fnc_newTest,

    ["V05", BUBBLES, "scout", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "V05" }],
        ["STR_mptest_V05_2"],
        ["STR_mptest_V05_3"]
    ], [["clean", "PASS"], ["flickers", "FAIL"], ["wrong", "FAIL"]]] call mptest_fnc_newTest,

    ["V06", RADIO_LINE, "radio", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "V06" }],
        ["STR_mptest_V06_2"],
        ["STR_mptest_V06_3", "client", { mptest_scene isEqualTo "V06" && { mptest_wallColour == 1 } }],
        ["STR_mptest_V06_4", "client", { mptest_scene isEqualTo "V06" && { mptest_wallColour == 2 } }]
    ], [["all", "PASS"], ["white", "FAIL"], ["sand", "FAIL"], ["dark", "FAIL"]]] call mptest_fnc_newTest,

    ["V07", RADIO_LINE, "listen", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "V07" }],
        ["STR_mptest_V07_2"]
    ], [["yes", "PASS"], ["no", "FAIL"]]] call mptest_fnc_newTest,

    ["V08", SETTINGS, "interact", [
        ["STR_mptest_ui_step1", "client", { mptest_scene isEqualTo "V08" }],
        ["STR_mptest_V08_2", "client", { mptest_scene isEqualTo "V08" && { !acrex_babel_feedback_set_enabled } }],
        ["STR_mptest_V08_3", "client", { mptest_scene isEqualTo "V08" && { acrex_babel_feedback_set_enabled } }],
        ["STR_mptest_V08_4", "client", { mptest_scene isEqualTo "V08" && { !acrex_babel_feedback_set_radioHud } }],
        ["STR_mptest_V08_5", "client", { mptest_scene isEqualTo "V08" && { acrex_babel_feedback_set_radioHud } }],
        ["STR_mptest_V08_6"]
    ], [["yes", "PASS"], ["late", "FAIL"], ["no", "FAIL"]]] call mptest_fnc_newTest
]
