/*
* Author: Zorn
* One test for the list (mptest_fnc_tests) with its usual text keys (STR_mptest_<id>_...) and the links that build its
* scene and bring the player back. No task has a target: its marker would be in the way of what the player has to judge.
*
* Arguments:
* 0: Test id <STRING>
* 1: Key of its group <STRING>
* 2: Task icon <STRING>
* 3: Steps, see mptest_fnc_tests of mptest.Altis <ARRAY>
* 4: Answers: [[code, "PASS"/"FAIL"], ...], the texts are STR_mptest_<id>_<code> <ARRAY>
* 5: Has a scene <BOOL> (default: true)
*
* Return Value:
* Test <HASHMAP>
*
* Example:
* ["V02", "STR_mptest_group_bubble", "talk1", [["STR_mptest_V02_2"]], [["yes", "PASS"], ["no", "FAIL"]]] call mptest_fnc_newTest;
*
* Public: No
*/

params ["_id", "_group", "_type", "_steps", "_answers", ["_scene", true]];

private _test = createHashMapFromArray [
    ["id", _id], ["group", _group], ["type", _type], ["steps", _steps],
    ["title", format ["STR_mptest_%1_title", _id]],
    ["why", format ["STR_mptest_%1_why", _id]],
    ["expected", format ["STR_mptest_%1_expected", _id]],
    ["question", format ["STR_mptest_%1_question", _id]],
    ["answers", _answers apply { [_x select 0, format ["STR_mptest_%1_%2", _id, _x select 0], _x select 1] }]
];
if ( _scene ) then {
    _test set ["links", [
        ["STR_mptest_go_setup", format ["[""%1""] spawn mptest_fnc_setup", _id]],
        ["STR_mptest_go_back", "call mptest_fnc_back"]
    ]];
};

_test
