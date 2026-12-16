/*
* Author: Zorn
* The tests of this mod, the one source for the player tasks, the diary, the checklist dialog and the report.
* Texts are stringtable keys (STR_mptest_<id>_...), so every player reads their own language.
* Ids are the test ids of the log lines. New tests go at the end of their group, so the ids stay the same.
* A test is a hash map:
*   id, title                  (needed)
*   task       false: no player task, the automatic checks do it (default: true)
*   group      key of the group the task belongs to
*   type       task icon (Task Framework)
*   why, who   why we test this, who is needed
*   steps      [[key], ...] done by the player, or [key, "server"/"client", {condition}]: the game detects it.
*              The condition gets [times of the detected steps] and runs on the server or on every client
*   expected   what should happen
*   question, answers  asked of the players: [[code, key, "PASS"/"FAIL"], ...]; without answers the game decides alone
*   reports    how many players have to say that it works (default: 1)
*   target     {object or position} of the task
*   links      [[key, expression], ...] in the text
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

#define GETTING_STARTED "STR_mptest_group_start"
#define RELAYS "STR_mptest_group_relays"
#define BABEL "STR_mptest_group_babel"
#define LOUDSPEAKER "STR_mptest_group_speaker"
#define YES_NO [["works", "STR_mptest_ui_works", "PASS"], ["broken", "STR_mptest_ui_broken", "FAIL"]]

// a teleport link: [text, expression]
private _fnc_go = { [format ["STR_mptest_go_%1", _this], format ["[""%1""] call mptest_fnc_teleport", _this]] };

private _fnc_test = {
    params ["_id", "_group", "_type", "_steps", ["_more", []]];
    private _test = createHashMapFromArray [
        ["id", _id], ["group", _group], ["type", _type], ["steps", _steps],
        ["title", format ["STR_mptest_%1_title", _id]],
        ["why", format ["STR_mptest_%1_why", _id]],
        ["who", format ["STR_mptest_%1_who", _id]],
        ["expected", format ["STR_mptest_%1_expected", _id]]
    ];
    _test merge [createHashMapFromArray _more, true];
    _test
};
// checked by the machines alone (mptest_fnc_runChecks, mptest_fnc_watch)
private _fnc_automatic = {
    createHashMapFromArray [["id", _this], ["title", format ["STR_mptest_%1_title", _this]], ["task", false], ["steps", []], ["expected", format ["STR_mptest_%1_expected", _this]]]
};

private _tests = [
    ["E01", GETTING_STARTED, "wait", [
        ["STR_mptest_E01_1", "client", { missionNamespace getVariable ["mptest_checksDone", false] }]
    ]] call _fnc_test,

    ["E02", GETTING_STARTED, "radio", [
        ["STR_mptest_E02_1", "client", { count ([] call acre_api_fnc_getCurrentRadioList) >= 3 }],
        ["STR_mptest_E02_2"],
        ["STR_mptest_E02_3", "client", { missionNamespace getVariable ["mptest_respawned", false] }],
        ["STR_mptest_E02_4", "client", { alive player && { mptest_respawned } && { count ([] call acre_api_fnc_getCurrentRadioList) >= 3 } }]
    ], [["answers", YES_NO]]] call _fnc_test,

    ["R01", RELAYS, "meet", [
        ["STR_mptest_R01_1", "client", { ["relay_medium", 0] call mptest_fnc_rackState }],
        ["STR_mptest_R01_2", "client", {
            params ["_times"];
            didJIP && { (missionNamespace getVariable ["mptest_joinTime", -1]) > (_times select 0) } && { ["relay_medium", 0] call mptest_fnc_rackState }
        }],
        ["STR_mptest_R01_3", "client", { ["relay_medium", 1] call mptest_fnc_rackState }]
    ], [
        ["target", { (missionNamespace getVariable ["relay_medium", objNull]) getVariable ["acrex_relay_rackObject", objNull] }],
        ["links", ["medium_tower" call _fnc_go]]
    ]] call _fnc_test,

    ["R02", RELAYS, "radio", [
        ["STR_mptest_R02_1", "client", { ["relay_medium", 12] call mptest_fnc_atTerminal }],
        ["STR_mptest_R02_2", "client", { (toLower ([] call acre_api_fnc_getCurrentRadio)) in (["relay_medium"] call mptest_fnc_rackRadiosOf) }],
        ["STR_mptest_R02_3", "client", { ["relay_large", 12] call mptest_fnc_atTerminal && { count (["relay_large"] call mptest_fnc_rackRadiosOf) == count getArray (configFile >> "CfgVehicles" >> "acrex_relay_large" >> "acrex_relay_racks") } }],
        ["STR_mptest_R02_4"]
    ], [
        ["answers", YES_NO],
        ["target", { (missionNamespace getVariable ["relay_medium", objNull]) getVariable ["acrex_relay_rackObject", objNull] }],
        ["links", ["medium_tower" call _fnc_go, "large_tower" call _fnc_go]]
    ]] call _fnc_test,

    ["R03", RELAYS, "talk", [
        ["STR_mptest_R03_1", "server", { "medium_a" call mptest_fnc_someoneAt && { "medium_b" call mptest_fnc_someoneAt } }],
        ["STR_mptest_R03_2"],
        ["STR_mptest_R03_3"]
    ], [
        ["reports", 2],
        ["question", "STR_mptest_R03_question"],
        ["answers", [["clear", "STR_mptest_R03_clear", "PASS"], ["noisy", "STR_mptest_R03_noisy", "FAIL"], ["nothing", "STR_mptest_R03_nothing", "FAIL"]]],
        ["target", { "medium_a" call mptest_fnc_point }],
        ["links", ["medium_a" call _fnc_go, "medium_b" call _fnc_go]]
    ]] call _fnc_test,

    ["R04", RELAYS, "interact", [
        ["STR_mptest_R04_1", "server", { "medium_a" call mptest_fnc_someoneAt && { "medium_b" call mptest_fnc_someoneAt } }],
        ["STR_mptest_R04_2", "client", { ["relay_medium", 0] call mptest_fnc_rackState }],
        ["STR_mptest_R04_3"],
        ["STR_mptest_R04_4"],
        ["STR_mptest_R04_5", "client", { ["relay_medium", 1] call mptest_fnc_rackState }]
    ], [
        ["reports", 2],
        ["question", "STR_mptest_R04_question"],
        ["answers", [["nothing", "STR_mptest_R04_nothing", "PASS"], ["weaker", "STR_mptest_R04_weaker", "PASS"], ["clear", "STR_mptest_R04_clear", "FAIL"]]],
        ["target", { (missionNamespace getVariable ["relay_medium", objNull]) getVariable ["acrex_relay_rackObject", objNull] }],
        ["links", ["medium_tower" call _fnc_go, "medium_a" call _fnc_go, "medium_b" call _fnc_go]]
    ]] call _fnc_test,

    ["R05", RELAYS, "destroy", [
        ["STR_mptest_R05_1", "server", { [relay_medium, relay_large] findIf { !alive _x } != -1 }],
        ["STR_mptest_R05_2", "server", { [relay_medium, relay_large] findIf { !alive _x && { isNull (_x getVariable ["acrex_relay_rackObject", objNull]) } } != -1 }],
        ["STR_mptest_R05_3"]
    ], [
        ["answers", YES_NO],
        ["target", { missionNamespace getVariable ["relay_large", objNull] }],
        ["links", ["large_tower" call _fnc_go]]
    ]] call _fnc_test,

    ["R06", RELAYS, "use", [
        ["STR_mptest_R06_1", "server", { ["acrex_relay_medium", "acrex_relay_large"] findIf { [_x, 1] call mptest_fnc_placedRelays isEqualTo [] } == -1 }],
        ["STR_mptest_R06_2", "client", {
            private _placed = (["acrex_relay_medium", 1] call mptest_fnc_placedRelays) + (["acrex_relay_large", 1] call mptest_fnc_placedRelays);
            _placed isNotEqualTo [] && { _placed findIf { count ([_x] call mptest_fnc_rackRadios) < count getArray (configOf (_x get "object") >> "acrex_relay_racks") } == -1 }
        }],
        ["STR_mptest_R06_3"],
        ["STR_mptest_R06_4"]
    ], [["answers", YES_NO]]] call _fnc_test,

    "R07" call _fnc_automatic,

    ["R08", RELAYS, "run", [
        ["STR_mptest_R08_1", "server", { count (call acrex_relay_fnc_getRelays) >= 8 }],
        ["STR_mptest_R08_2"],
        ["STR_mptest_R08_3"]
    ], [
        ["question", "STR_mptest_R08_question"],
        ["answers", [["smooth", "STR_mptest_R08_smooth", "PASS"], ["stutters", "STR_mptest_R08_stutters", "FAIL"]]]
    ]] call _fnc_test,

    "R09" call _fnc_automatic,

    ["B01", BABEL, "talk1", [
        ["STR_mptest_B01_1", "server", {
            private _players = [] call CBA_fnc_players;
            (_players select { side group _x isEqualTo east }) findIf { private _a = _x; _players findIf { side group _x isEqualTo west && { _x distance _a < 10 } } != -1 } != -1
        }],
        ["STR_mptest_B01_2", "client", { (missionNamespace getVariable ["acrex_babel_feedback_speakers", []]) isNotEqualTo [] }],
        ["STR_mptest_B01_3"],
        ["STR_mptest_B01_4"]
    ], [
        ["answers", YES_NO],
        ["target", { missionNamespace getVariable ["mptest_base", [0, 0, 0]] }],
        ["links", ["base" call _fnc_go]]
    ]] call _fnc_test,

    ["L01", LOUDSPEAKER, "listen", [
        ["STR_mptest_L01_1", "client", { player distance (missionNamespace getVariable ["mptest_station", objNull]) < 15 }],
        ["STR_mptest_L01_2", "client", {
            private _radios = (([mptest_station] call acre_api_fnc_getVehicleRacks) apply { [_x] call acre_api_fnc_getMountedRackRadio }) select { "acre_prc152_id_" in toLower _x };
            _radios findIf { [_x] call acre_api_fnc_isRadioSpeaker } != -1
        }],
        ["STR_mptest_L01_3"],
        ["STR_mptest_L01_4"]
    ], [
        ["answers", YES_NO],
        ["target", { missionNamespace getVariable ["mptest_station", objNull] }],
        ["links", ["station" call _fnc_go]]
    ]] call _fnc_test,

    ["L02", LOUDSPEAKER, "radio", [
        ["STR_mptest_L02_1", "client", { "acre_prc117f" in toLower ([] call acre_api_fnc_getCurrentRadio) && { player distance (missionNamespace getVariable ["mptest_station", objNull]) < 15 } }],
        ["STR_mptest_L02_2"]
    ], [
        ["question", "STR_mptest_L02_question"],
        ["answers", [["none", "STR_mptest_L02_none", "PASS"], ["option", "STR_mptest_L02_option", "FAIL"]]],
        ["target", { missionNamespace getVariable ["mptest_station", objNull] }],
        ["links", ["station" call _fnc_go]]
    ]] call _fnc_test
];

// only with a build that has them (PR #15)
private _babel = [];
if ( !isNil "acrex_babel_feedback_fnc_updateRadioHud" ) then {
    _babel pushBack (["B03", BABEL, "radio", [["STR_mptest_B03_1"], ["STR_mptest_B03_2"], ["STR_mptest_B03_3"]], [["answers", YES_NO]]] call _fnc_test);
};
if ( !isNil "acrex_babel_feedback_fnc_getSight" ) then {
    _babel pushBack (["B04", BABEL, "scout", [
        ["STR_mptest_B04_1"], ["STR_mptest_B04_2"], ["STR_mptest_B04_3"]
    ], [["answers", YES_NO], ["links", ["base" call _fnc_go]]]] call _fnc_test);
};
private _index = (_tests findIf { (_x get "id") isEqualTo "B01" }) + 1;

(_tests select [0, _index]) + _babel + (_tests select [_index])
