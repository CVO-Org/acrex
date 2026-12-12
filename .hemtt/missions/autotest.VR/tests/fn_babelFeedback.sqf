/*
* Author: Zorn
* Suite: babel_feedback - language icon above speakers.
* Remote speakers are simulated: the test sets ACRE's language id on an AI unit and raises
* ACRE's "acre_remoteStartedSpeaking" / "acre_remoteStoppedSpeaking" events itself,
* the same way ACRE's fnc_remoteStartSpeaking does. No TeamSpeak needed.
* What the icon looks like can't be checked here (drawIcon3D is not in screenshots) - only that
* the speakers are tracked, dropped and drawn without script errors.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["babelFeedback"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

[
    ["Addon loaded", {
        params ["_ctx"];
        private _patch = configFile >> "CfgPatches" >> "acrex_babel_feedback";

        ["CfgPatches acrex_babel_feedback exists", isClass _patch] call autotest_fnc_check;
        ["needs acre_sys_core", "acre_sys_core" in getArray (_patch >> "requiredAddons"), getArray (_patch >> "requiredAddons")] call autotest_fnc_check;

        private _missing = [];
        {
            private _name = format ["acrex_babel_feedback_fnc_%1", configName _x];
            if !( (missionNamespace getVariable [_name, 0]) isEqualType {} ) then { _missing pushBack _name };
        } forEach ("true" configClasses (configFile >> "CfgFunctions" >> "acrex_babel_feedback" >> "babel_feedback"));
        ["all functions compiled", _missing isEqualTo [], _missing] call autotest_fnc_check;

        ["speaker list exists", !isNil "acrex_babel_feedback_speakers"] call autotest_fnc_check;
        ["setting enabled defined", !isNil "acrex_babel_feedback_set_enabled"] call autotest_fnc_check;
    }],

    ["Own voice volume is published", {
        params ["_ctx"];
        private _expected = missionNamespace getVariable ["acre_api_selectableCurveScale", 0.7];
        private _ok = [{ (acre_player getVariable ["acrex_babel_feedback_voiceScale", -1]) == (missionNamespace getVariable ["acre_api_selectableCurveScale", 0.7]) }, 5] call autotest_fnc_waitFor;
        ["voiceScale on acre_player within 5 s", _ok, acre_player getVariable ["acrex_babel_feedback_voiceScale", -1]] call autotest_fnc_check;
        ["matches ACRE's curve scale", acre_player getVariable ["acrex_babel_feedback_voiceScale", -1], _expected] call autotest_fnc_checkEqual;
    }, 30],

    ["Babel languages set up", {
        params ["_ctx"];
        if ((missionNamespace getVariable ["acre_sys_core_languages", []]) isEqualTo []) then {
            ["en", "English"] call acre_api_fnc_babelAddLanguageType;
            ["ru", "Russian"] call acre_api_fnc_babelAddLanguageType;
            ["pashtu", "Pashtu"] call acre_api_fnc_babelAddLanguageType;
        };
        ["en", "ru"] call acre_api_fnc_babelSetSpokenLanguages;

        ["three languages", count acre_sys_core_languages, 3] call autotest_fnc_checkEqual;
        ["speaking en (id 0)", call acre_api_fnc_babelGetSpeakingLanguageId, 0] call autotest_fnc_checkEqual;
        ["know en and ru", ACRE_SPOKEN_LANGUAGES, [0, 1]] call autotest_fnc_checkEqual;
        _ctx set ["languages", true];
    }],

    ["Abbreviations", {
        params ["_ctx"];
        if !(_ctx getOrDefault ["languages", false]) exitWith { ["languages not set up"] call autotest_fnc_skip };

        ["en -> EN", [0] call acrex_babel_feedback_fnc_getAbbreviation, "EN"] call autotest_fnc_checkEqual;
        ["pashtu -> PAS", [2] call acrex_babel_feedback_fnc_getAbbreviation, "PAS"] call autotest_fnc_checkEqual;
        ["unknown id -> ?", [99] call acrex_babel_feedback_fnc_getAbbreviation, "?"] call autotest_fnc_checkEqual;

        ["setAbbreviation accepts", ["Pashtu", "PS"] call acrex_babel_feedback_fnc_setAbbreviation, true] call autotest_fnc_checkEqual;
        ["override used (key case ignored)", [2] call acrex_babel_feedback_fnc_getAbbreviation, "PS"] call autotest_fnc_checkEqual;
        ["empty abbreviation refused", ["ru", ""] call acrex_babel_feedback_fnc_setAbbreviation, false] call autotest_fnc_checkEqual;

        // restore
        acrex_babel_feedback_abbreviations deleteAt "pashtu";
        acrex_babel_feedback_abbreviationCache = createHashMap;
    }],

    ["Speakers are tracked and dropped", {
        params ["_ctx"];
        if !(_ctx getOrDefault ["languages", false]) exitWith { ["languages not set up"] call autotest_fnc_skip };

        private _group = createGroup [west, true];
        private _speaker = _group createUnit ["B_Soldier_F", player getRelPos [8, 0], [], 0, "CAN_COLLIDE"];
        private _zeus    = _group createUnit ["B_Soldier_F", player getRelPos [8, 30], [], 0, "CAN_COLLIDE"];
        _ctx set ["units", [_speaker, _zeus]];

        // what ACRE's fnc_remoteStartSpeaking does before raising the event
        _speaker setVariable ["acre_sys_core_languageId", 1];
        _zeus    setVariable ["acre_sys_core_languageId", 1];

        ["acre_remoteStartedSpeaking", [_speaker, 0, ""]] call CBA_fnc_localEvent;
        ["acre_remoteStartedSpeaking", [_zeus, 6, ""]] call CBA_fnc_localEvent;

        ["direct speaker tracked", _speaker in acrex_babel_feedback_speakers] call autotest_fnc_check;
        ["marked as speaking", _speaker getVariable ["acrex_babel_feedback_speakingUntil", 0], -1] call autotest_fnc_checkEqual;
        ["zeus speaking type ignored", !(_zeus in acrex_babel_feedback_speakers)] call autotest_fnc_check;

        // still tracked a few frames later (the draw handler must not drop a speaking unit)
        uiSleep 1;
        ["still tracked after 1 s", _speaker in acrex_babel_feedback_speakers] call autotest_fnc_check;

        ["acre_remoteStoppedSpeaking", [_speaker]] call CBA_fnc_localEvent;
        private _until = _speaker getVariable ["acrex_babel_feedback_speakingUntil", 0];
        ["linger time set", _until > CBA_missionTime, [_until, CBA_missionTime]] call autotest_fnc_check;

        private _linger = acrex_babel_feedback_set_lingerTime;
        private _dropped = [{ !(_this in acrex_babel_feedback_speakers) }, _linger + 5, _speaker] call autotest_fnc_waitFor;
        ["dropped after the linger time", _dropped, _linger] call autotest_fnc_check;
    }, 60],

    ["Draw runs in every fade mode, with and without size by volume", {
        params ["_ctx"];
        private _units = _ctx getOrDefault ["units", []];
        if (_units isEqualTo []) exitWith { ["no test units"] call autotest_fnc_skip };
        _units params ["_speaker"];

        private _fadeMode = acrex_babel_feedback_set_fadeMode;
        private _scale    = acrex_babel_feedback_set_scaleWithVolume;
        private _sizeByVolume = acrex_babel_feedback_set_sizeByVolume;

        ["acre_remoteStartedSpeaking", [_speaker, 0, ""]] call CBA_fnc_localEvent;

        // script errors here are put on this test by the runner
        {
            acrex_babel_feedback_set_sizeByVolume = _x;
            {
                acrex_babel_feedback_set_fadeMode = _x;
                call acrex_babel_feedback_fnc_draw;
            } forEach [0, 1, 2];
        } forEach [true, false];

        // whispering speaker
        _speaker setVariable ["acrex_babel_feedback_voiceScale", 0.1];
        acrex_babel_feedback_set_scaleWithVolume = true;
        call acrex_babel_feedback_fnc_draw;

        ["speaker still tracked", _speaker in acrex_babel_feedback_speakers] call autotest_fnc_check;
        ["draw ran", true] call autotest_fnc_check;

        // restore
        acrex_babel_feedback_set_fadeMode        = _fadeMode;
        acrex_babel_feedback_set_sizeByVolume    = _sizeByVolume;
        acrex_babel_feedback_set_scaleWithVolume = _scale;
        ["acre_remoteStoppedSpeaking", [_speaker]] call CBA_fnc_localEvent;
        { deleteVehicle _x } forEach _units;
    }]
]
