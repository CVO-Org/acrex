/*
* Author: Zorn
* The tests of the singleplayer environment, in the order of the task list. What a test consists of is described in
* mptest.Altis\functions\fn_tests.sqf. Only what a person has to judge: what a script can check is in autotest.VR.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* call mptest_fnc_tests;
*
* Public: No
*/

// the note of the last answer to T01. A click on an answer in the text leaves "answer: <code>" there, the window the typed note
mptest_taskNote = { ((missionNamespace getVariable ["mptest_marks", createHashMap]) getOrDefault ["T01", ["", ""]]) select 1 };

[
    ["T01", "STR_mptest_group_start", "documents", [
        ["STR_mptest_T01_1", "client", { private _note = call mptest_taskNote; _note isNotEqualTo "" && { (_note find "answer: ") != 0 } }],
        ["STR_mptest_T01_2", "client", { ((call mptest_taskNote) find "answer: ") == 0 }]
    ], [["yes", "PASS"], ["no", "FAIL"]], false] call mptest_fnc_newTest
] + (call mptest_fnc_testsBabel) + (call mptest_fnc_testsRelays)
