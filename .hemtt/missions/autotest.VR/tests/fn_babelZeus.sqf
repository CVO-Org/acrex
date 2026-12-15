/*
* Author: Zorn
* Suite: babel_feedback - Zeus view of every player's current language.
* The autotest has one player only, so other players are AI units with the published language set by hand.
* What a tag looks like can't be checked here - the list of tags to draw (acrex_babel_feedback_fnc_getZeusIcons) is.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["babelZeus"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

[
    ["Own current language is published", {
        params ["_ctx"];
        private _published = { acre_player getVariable ["acrex_babel_feedback_languageId", -1] };

        // mission without Babel languages
        private _languages = missionNamespace getVariable ["acre_sys_core_languages", []];
        acre_sys_core_languages = [];
        call acrex_babel_feedback_fnc_publishLanguage;
        ["no Babel languages: nothing published", call _published, -1] call autotest_fnc_checkEqual;
        acre_sys_core_languages = _languages;

        if (_languages isEqualTo []) then {
            ["en", "English"] call acre_api_fnc_babelAddLanguageType;
            ["ru", "Russian"] call acre_api_fnc_babelAddLanguageType;
            ["pashtu", "Pashtu"] call acre_api_fnc_babelAddLanguageType;
        };
        ["en", "ru"] call acre_api_fnc_babelSetSpokenLanguages;
        ["en"] call acre_api_fnc_babelSetSpeakingLanguage;

        // published by the addon itself, without a call from here
        ["en published", [{ (acre_player getVariable ["acrex_babel_feedback_languageId", -1]) == 0 }, 5] call autotest_fnc_waitFor, call _published] call autotest_fnc_check;
        ["ru"] call acre_api_fnc_babelSetSpeakingLanguage;
        ["switched to ru without speaking: published", [{ (acre_player getVariable ["acrex_babel_feedback_languageId", -1]) == 1 }, 5] call autotest_fnc_waitFor, call _published] call autotest_fnc_check;
        ["en"] call acre_api_fnc_babelSetSpeakingLanguage;

        // client the mission gave no spoken languages: what it would send when speaking, ACRE's current language
        private _spoken = ACRE_SPOKEN_LANGUAGES;
        ACRE_SPOKEN_LANGUAGES = [];
        call acrex_babel_feedback_fnc_publishLanguage;
        ["no spoken languages set: ACRE's current language", call _published, call acre_api_fnc_babelGetSpeakingLanguageId] call autotest_fnc_checkEqual;
        ACRE_SPOKEN_LANGUAGES = _spoken;

        // after a respawn the new unit may already have the value, but only on this machine: it has to be sent again.
        // Can't be seen with one client, so this only checks that the new unit is noticed
        acrex_babel_feedback_publishedUnit = objNull;
        call acrex_babel_feedback_fnc_publishLanguage;
        ["new unit noticed", acrex_babel_feedback_publishedUnit, acre_player] call autotest_fnc_checkEqual;
        _ctx set ["languages", true];
    }, 30],

    ["Tag list: who gets a tag, with which language", {
        params ["_ctx"];
        if !(_ctx getOrDefault ["languages", false]) exitWith { ["languages not set up"] call autotest_fnc_skip };

        private _group = createGroup [civilian, true];
        private _units = [[15, -10], [15, 10]] apply {
            private _unit = _group createUnit ["C_man_1", player getRelPos _x, [], 0, "CAN_COLLIDE"];
            _unit disableAI "MOVE";
            _unit
        };
        _units params ["_first", "_second"];
        uiSleep 0.3;

        private _texts = {
            private _list = ([_units] call acrex_babel_feedback_fnc_getZeusIcons) apply { (_x select 2) select 6 };
            _list sort true;
            _list
        };

        ["nothing published: no tags", call _texts, []] call autotest_fnc_checkEqual;

        _first setVariable ["acrex_babel_feedback_languageId", 0];
        _second setVariable ["acrex_babel_feedback_languageId", 2];
        ["both named, also a language I don't know", call _texts, ["EN", "PAS"]] call autotest_fnc_checkEqual;

        private _size = { ((([[_first]] call acrex_babel_feedback_fnc_getZeusIcons) param [0, []]) param [2, []]) param [4, 0] };
        private _near = call _size;
        _first setPosATL (player getRelPos [300, 0]);
        uiSleep 0.3;
        private _far = call _size;
        ["smaller at 300 m", _far > 0 && _far < _near, [_near, _far]] call autotest_fnc_check;
        _first setPosATL (player getRelPos [700, 0]);
        uiSleep 0.3;
        ["beyond the limit: no tag", call _texts, ["PAS"]] call autotest_fnc_checkEqual;

        _second hideObject true;
        ["hidden unit: no tag", call _texts, []] call autotest_fnc_checkEqual;
        _second hideObject false;

        private _languages = acre_sys_core_languages;
        acre_sys_core_languages = [];
        private _none = call _texts;
        acre_sys_core_languages = _languages;
        ["mission without Babel languages: no tags", _none, []] call autotest_fnc_checkEqual;

        _second setDamage 1;
        ["dead unit: no tag", call _texts, []] call autotest_fnc_checkEqual;

        // player left and the unit is gone, while the list still holds it
        _first setPosATL (player getRelPos [15, 0]);
        uiSleep 0.3;
        ["back in range: tag", call _texts, ["EN"]] call autotest_fnc_checkEqual;
        deleteVehicle _first;
        uiSleep 0.3;
        ["unit gone: no tag, no error", call _texts, []] call autotest_fnc_checkEqual;

        deleteVehicle _second;
    }, 30],

    ["Crew of one vehicle: one tag per language, stacked", {
        params ["_ctx"];
        if !(_ctx getOrDefault ["languages", false]) exitWith { ["languages not set up"] call autotest_fnc_skip };

        private _vehicle = createVehicle ["B_MRAP_01_F", player getRelPos [20, 0], [], 0, "CAN_COLLIDE"];
        private _group = createGroup [west, true];
        private _crew = [0, 0, 1] apply {
            private _unit = _group createUnit ["B_Soldier_F", [0, 0, 0], [], 0, "NONE"];
            _unit setVariable ["acrex_babel_feedback_languageId", _x];
            _unit moveInAny _vehicle;
            _unit
        };
        private _seated = [{ (_this findIf { isNull objectParent _x }) == -1 }, 5, _crew] call autotest_fnc_waitFor;
        ["crew seated", _seated] call autotest_fnc_check;
        uiSleep 0.3;

        private _icons = [_crew] call acrex_babel_feedback_fnc_getZeusIcons;
        private _texts = _icons apply { (_x select 2) select 6 };
        _texts sort true;
        ["two languages, two tags", _texts, ["EN", "RU"]] call autotest_fnc_checkEqual;
        private _positions = _icons apply { (_x select 2) select 2 };
        ["tags apart from each other", count _positions == 2 && { (_positions select 0) distance (_positions select 1) > 0.1 }, _positions] call autotest_fnc_check;

        { deleteVehicle _x } forEach _crew;
        deleteVehicle _vehicle;
    }, 30],

    ["Zeus interface: the player's own tag, setting", {
        params ["_ctx"];
        if !(_ctx getOrDefault ["languages", false]) exitWith { ["languages not set up"] call autotest_fnc_skip };

        private _setting = acrex_babel_feedback_set_zeusView;
        ["setting on by default", ["acrex_babel_feedback_set_zeusView", "default"] call CBA_settings_fnc_get, true] call autotest_fnc_checkEqual;

        private _logicGroup = createGroup sideLogic;
        private _module = _logicGroup createUnit ["ModuleCurator_F", [0, 0, 0], [], 0, "NONE"];
        player assignCurator _module;
        private _assigned = [{ getAssignedCuratorLogic player isEqualTo _this }, 10, _module] call autotest_fnc_waitFor;
        ["player is Zeus", _assigned] call autotest_fnc_check;

        acrex_babel_feedback_set_zeusView = true;
        openCuratorInterface;
        private _open = [{ !isNull findDisplay 312 && { !isNull curatorCamera } }, 10] call autotest_fnc_waitFor;
        ["Zeus interface open", _open] call autotest_fnc_check;

        if (_open) then {
            private _cameraPos = (getPosASL player) vectorAdd [0, -15, 8];
            curatorCamera setPosASL _cameraPos;
            curatorCamera setVectorDirAndUp [_cameraPos vectorFromTo (eyePos player), [0, 0, 1]];
            private _hasTag = [{ ([allPlayers] call acrex_babel_feedback_fnc_getZeusIcons) isNotEqualTo [] }, 10] call autotest_fnc_waitFor;
            ["tag for the player, seen from the Zeus camera", _hasTag] call autotest_fnc_check;

            // a few frames with the tags drawn, then with the setting off - script errors here are put on this test by the runner
            uiSleep 0.5;
            acrex_babel_feedback_set_zeusView = false;
            uiSleep 0.2;
            (findDisplay 312) closeDisplay 2;
        };
        ["Zeus interface closed", [{ isNull findDisplay 312 }, 10] call autotest_fnc_waitFor] call autotest_fnc_check;

        // restore
        acrex_babel_feedback_set_zeusView = _setting;
        unassignCurator _module;
        deleteVehicle _module;
        deleteGroup _logicGroup;
    }, 60]
]
