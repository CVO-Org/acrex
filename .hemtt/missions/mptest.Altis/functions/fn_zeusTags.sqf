/*
* Author: Zorn
* The language tags of the Zeus view (addon babel_feedback) in the two-player scenario: one step on a client
* (scheduled, called by mptest_fnc_scenarioClient for mptest_fnc_scenarioZeus).
* A tag is read from acrex_babel_feedback_fnc_getZeusIcons, the function that gives the addon its tags to draw. They are
* drawn only while the Zeus interface is open, so that is written down as well.
*
* Arguments:
* 0: "language", "open", "tags", "watch", "stop" or "close" <STRING>
* 1: language: ID of the language to speak <STRING>; open: position ATL to look at <ARRAY>
*
* Return Value:
* language: [ms since the full hour]
* open: [Zeus interface open, ms until every other player had a tag (-1: not within 10 s)]
* tags: [Zeus interface open, setting on, [[name, alive, text of the tag or "", published language], ...]] for the other players
* stop: [changes [[ms since the full hour, [[netId, alive, text of the tag or ""], ...]], ...], frames with the Zeus interface open, all frames]
*
* Example:
* ["language", "ru"] call mptest_fnc_zeusTags
*
* Public: No
*/

params ["_step", ["_argument", ""]];

// text of the tag of one unit, "" without one
mptest_zeusTag = {
    ((([[_this]] call acrex_babel_feedback_fnc_getZeusIcons) param [0, []]) param [2, []]) param [6, ""]
};
// hours left out: a number this big would not be exact any more
mptest_zeusNow = {
    systemTimeUTC params ["", "", "", "", "_minute", "_second", "_ms"];
    (_minute * 60 + _second) * 1000 + _ms
};

switch ( _step ) do {

    case "language": {
        ["en", "ru"] call acre_api_fnc_babelSetSpokenLanguages;
        [_argument] call acre_api_fnc_babelSetSpeakingLanguage;
        [call mptest_zeusNow]
    };

    case "open": {
        openMap false;
        private _end = diag_tickTime + 10;
        waitUntil { !isNull getAssignedCuratorLogic player || { diag_tickTime > _end } };
        openCuratorInterface;
        waitUntil { (!isNull findDisplay 312 && { !isNull curatorCamera }) || { diag_tickTime > _end } };
        if ( isNull findDisplay 312 ) exitWith { [false, -1] };
        private _open = diag_tickTime;
        private _camera = [_argument vectorAdd [0, -50, 20], _argument, 0] spawn BIS_fnc_setCuratorCamera;
        private _there = false;
        waitUntil {
            _there = (allPlayers - [player]) findIf { (_x call mptest_zeusTag) isEqualTo "" } == -1;
            _there || { diag_tickTime > _open + 10 }
        };
        [true, [-1, round ((diag_tickTime - _open) * 1000)] select _there]
    };

    case "tags": {
        [
            !isNull findDisplay 312,
            missionNamespace getVariable ["acrex_babel_feedback_set_zeusView", "?"],
            (allPlayers - [player]) apply { [name _x, alive _x, _x call mptest_zeusTag, _x getVariable ["acrex_babel_feedback_languageId", -1]] }
        ]
    };

    case "watch": {
        mptest_zeusChanges = [];
        mptest_zeusFrames = [0, 0];
        mptest_zeusHandler = addMissionEventHandler ["EachFrame", {
            private _open = !isNull findDisplay 312;
            mptest_zeusFrames set [1, (mptest_zeusFrames select 1) + 1];
            if ( _open ) then { mptest_zeusFrames set [0, (mptest_zeusFrames select 0) + 1] };
            private _value = (allPlayers - [player]) apply { [netId _x, alive _x, if ( _open ) then { _x call mptest_zeusTag } else { "" }] };
            if ( mptest_zeusChanges isEqualTo [] || { ((mptest_zeusChanges select (count mptest_zeusChanges - 1)) select 1) isNotEqualTo _value } ) then {
                mptest_zeusChanges pushBack [call mptest_zeusNow, _value];
            };
        }];
        [true]
    };

    case "stop": {
        removeMissionEventHandler ["EachFrame", mptest_zeusHandler];
        [mptest_zeusChanges] + mptest_zeusFrames
    };

    // into a vehicle, or out of it with objNull: [in a vehicle now]
    case "vehicle": {
        if ( isNull _argument ) then { moveOut player } else { player moveInAny _argument };
        uiSleep 1;
        [!isNull objectParent player]
    };

    case "close": {
        (findDisplay 312) closeDisplay 2;
        [true]
    };

    default { [] };
}
