/*
* Author: Zorn
* Suite: babel_feedback - language icon above speakers.
* Remote speakers are simulated: the test sets ACRE's language id on an AI unit and raises
* ACRE's "acre_remoteStartedSpeaking" / "acre_remoteStoppedSpeaking" events itself,
* the same way ACRE's fnc_remoteStartSpeaking does. No TeamSpeak needed.
* What the icon looks like can't be checked here (drawIcon3D is not in screenshots), but the list of icons
* to draw (acrex_babel_feedback_fnc_getIcons) is.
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
        // no linger time yet: far in the future, the timeout for a stop event that never comes
        private _left = (_speaker getVariable ["acrex_babel_feedback_speakingUntil", 0]) - CBA_missionTime;
        ["marked as speaking, with the timeout", _left > 60, _left] call autotest_fnc_check;
        ["zeus speaking type ignored", !(_zeus in acrex_babel_feedback_speakers)] call autotest_fnc_check;

        // still tracked a few frames later (the draw handler must not drop a speaking unit)
        uiSleep 1;
        ["still tracked after 1 s", _speaker in acrex_babel_feedback_speakers] call autotest_fnc_check;

        ["acre_remoteStoppedSpeaking", [_speaker]] call CBA_fnc_localEvent;
        private _until = _speaker getVariable ["acrex_babel_feedback_speakingUntil", 0];
        ["linger time set", _until > CBA_missionTime && _until < CBA_missionTime + 5, [_until, CBA_missionTime]] call autotest_fnc_check;

        // the linger time runs on mission time, which crawls while the game loads (e.g. ACE terrain init) - wait generously in real time
        private _dropped = [{ !(_this in acrex_babel_feedback_speakers) }, 30, _speaker] call autotest_fnc_waitFor;
        ["dropped after the linger time", _dropped] call autotest_fnc_check;

        // connection lost mid-sentence: no stop event, the unit stays
        ["acre_remoteStartedSpeaking", [_speaker, 1, ""]] call CBA_fnc_localEvent;
        _speaker setVariable ["acrex_babel_feedback_speakingUntil", CBA_missionTime];
        { if ((_x select 0) isEqualTo _speaker) then { _x set [3, CBA_missionTime] } } forEach acrex_babel_feedback_radioTransmissions;
        call acrex_babel_feedback_fnc_draw;
        call acrex_babel_feedback_fnc_updateRadioHud;
        ["no stop event: icon dropped after the timeout", !(_speaker in acrex_babel_feedback_speakers)] call autotest_fnc_check;
        ["no stop event: radio line dropped after the timeout", (acrex_babel_feedback_radioTransmissions findIf { (_x select 0) isEqualTo _speaker }) == -1] call autotest_fnc_check;
    }, 60],

    ["Icon list: language, voice volume and range", {
        params ["_ctx"];
        private _units = _ctx getOrDefault ["units", []];
        if (_units isEqualTo []) exitWith { ["no test units"] call autotest_fnc_skip };
        _units params ["_speaker"];

        private _settings = ["range", "iconSize", "alphaMax", "showUnknownName", "lineOfSight"] apply { "acrex_babel_feedback_set_" + _x };
        private _before   = _settings apply { missionNamespace getVariable _x };
        { missionNamespace setVariable [_x, [30, 1, 1, false, false] select _forEachIndex] } forEach _settings;

        ["en", "ru"] call acre_api_fnc_babelSetSpokenLanguages;
        ["en"] call acre_api_fnc_babelSetSpeakingLanguage;
        _speaker setVariable ["acrex_babel_feedback_voiceScale", 0.7];
        ["acre_remoteStartedSpeaking", [_speaker, 0, ""]] call CBA_fnc_localEvent;

        // the only speaker's drawIcon3D arguments, [] without an icon: 1 colors, 3 width, 6 text, 13 text offset
        private _icon = { ((call acrex_babel_feedback_fnc_getIcons) param [0, []]) param [2, []] };
        // the drawn position follows a frame later
        private _setDistance = { _speaker setPosATL (player getRelPos [_this, 0]); uiSleep 0.3 };

        8 call _setDistance;
        private _normal = call _icon;
        ["known language: abbreviation", _normal param [6, ""], "RU"] call autotest_fnc_checkEqual;
        ([] call acrex_babel_feedback_fnc_getIconScale) params ["_scaleW", "_scaleH", "_scaleOffset"];
        ["normal volume, close: size from the setting", abs ((_normal param [3, 0]) - _scaleW) < 0.001 && abs ((_normal param [4, 0]) - _scaleH) < 0.001, _normal select [3, 2]] call autotest_fnc_check;
        ["text offset follows the interface size", abs ((_normal param [13, 0]) - acrex_babel_feedback_textOffsetY * _scaleOffset) < 0.0001, _normal param [13, 0]] call autotest_fnc_check;

        _speaker setVariable ["acre_sys_core_languageId", 0];
        ["my own language: no icon", call _icon, []] call autotest_fnc_checkEqual;

        _speaker setVariable ["acre_sys_core_languageId", 2];
        private _unknown = call _icon;
        ["unknown language: ?", _unknown param [6, ""], "?"] call autotest_fnc_checkEqual;
        private _swapped = +(_normal param [1, []]);
        reverse _swapped;
        ["unknown language: colors the other way round", _unknown param [1, []], _swapped] call autotest_fnc_checkEqual;
        acrex_babel_feedback_set_showUnknownName = true;
        ["unknown language with the setting on: abbreviation", (call _icon) param [6, ""], "PAS"] call autotest_fnc_checkEqual;
        _speaker setVariable ["acre_sys_core_languageId", 1];

        // range 30 m at normal volume: whisper about 4 m, shout about 56 m
        _speaker setVariable ["acrex_babel_feedback_voiceScale", 0.1];
        ["whisper at 8 m: out of range", call _icon, []] call autotest_fnc_checkEqual;
        _speaker setVariable ["acrex_babel_feedback_voiceScale", 1.3];
        ["shout at 8 m: bigger than normal volume", ((call _icon) param [3, 0]) > 1, (call _icon) param [3, 0]] call autotest_fnc_check;
        45 call _setDistance;
        private _shoutFar = call _icon;
        ["shout at 45 m: in range", _shoutFar isNotEqualTo []] call autotest_fnc_check;
        _speaker setVariable ["acrex_babel_feedback_voiceScale", 0.7];
        ["normal at 45 m: out of range", call _icon, []] call autotest_fnc_checkEqual;
        22 call _setDistance;
        private _normalMid = call _icon;
        ["shout at 45 m: smaller than normal at 22 m", (_shoutFar param [3, 1]) < (_normalMid param [3, 0]), [_shoutFar param [3, 1], _normalMid param [3, 0]]] call autotest_fnc_check;
        private _alpha = { ((_this param [1, [[]]]) select 0) param [3, 1] };
        ["shout at 45 m: more transparent than normal at 22 m", (_shoutFar call _alpha) < (_normalMid call _alpha), [_shoutFar call _alpha, _normalMid call _alpha]] call autotest_fnc_check;
        25 call _setDistance;
        private _far = call _icon;
        ["normal at 25 m: smaller", (_far param [3, 1]) < 1 && (_far param [3, 1]) > 0, _far param [3, 1]] call autotest_fnc_check;
        private _farAlpha = ((_far param [1, [[]]]) select 0) param [3, 1];
        ["normal at 25 m: more transparent", _farAlpha < 1 && _farAlpha > 0, _farAlpha] call autotest_fnc_check;

        call acrex_babel_feedback_fnc_draw;

        // restore
        { missionNamespace setVariable [_x, _before select _forEachIndex] } forEach _settings;
        ["acre_remoteStoppedSpeaking", [_speaker]] call CBA_fnc_localEvent;
        { deleteVehicle _x } forEach _units;
    }],

    ["Radio HUD: line per receiving own radio for a transmission in another language", {
        private _radioHud = acrex_babel_feedback_set_radioHud;
        private _radioHudName = acrex_babel_feedback_set_radioHudName;
        acrex_babel_feedback_set_radioHudName = true; // off by default, on here to check it
        ["en", "ru"] call acre_api_fnc_babelSetSpokenLanguages;
        ["en"] call acre_api_fnc_babelSetSpeakingLanguage;
        acrex_babel_feedback_set_radioHud = true;

        // a radio for the player - ACRE gives it an id a moment later
        private _hadRadios = [] call acre_api_fnc_getCurrentRadioList;
        player addItem "ACRE_PRC343";
        private _gotRadio = [{ ([] call acre_api_fnc_getCurrentRadioList) isNotEqualTo [] }, 20] call autotest_fnc_waitFor;
        ["player has an ACRE radio", _gotRadio] call autotest_fnc_check;
        private _ownRadio = ([] call acre_api_fnc_getCurrentRadioList) param [0, ""];

        private _group = createGroup [civilian, true];
        private _speaker = _group createUnit ["C_man_1", player getRelPos [400, 180], [], 0, "CAN_COLLIDE"];
        private _zeus    = _group createUnit ["C_man_1", player getRelPos [400, 160], [], 0, "CAN_COLLIDE"];
        _speaker setVariable ["acre_sys_core_languageId", ["ru"] call acre_api_fnc_babelGetLanguageId];
        _zeus    setVariable ["acre_sys_core_languageId", ["ru"] call acre_api_fnc_babelGetLanguageId];

        // the speaker transmits on the player's own radio id: same channel, so it receives
        ["acre_remoteStartedSpeaking", [_speaker, 1, _ownRadio]] call CBA_fnc_localEvent;
        ["acre_remoteStartedSpeaking", [_zeus, 6, ""]] call CBA_fnc_localEvent;

        private _entry = acrex_babel_feedback_radioTransmissions param [acrex_babel_feedback_radioTransmissions findIf { (_x select 0) isEqualTo _speaker }, []];
        ["transmission listed", _entry isNotEqualTo []] call autotest_fnc_check;
        ["zeus not listed", (acrex_babel_feedback_radioTransmissions findIf { (_x select 0) isEqualTo _zeus }) == -1] call autotest_fnc_check;
        ["own radio receives it", _ownRadio in (_entry param [2, []]), [_ownRadio, _entry]] call autotest_fnc_check;

        ["one line (ru, I speak en)", call acrex_babel_feedback_fnc_updateRadioHud, 1] call autotest_fnc_checkEqual;
        private _line = acrex_babel_feedback_radioHudState param [0, []];
        ["bubble shows the abbreviation", _line param [1, ""], "RU"] call autotest_fnc_checkEqual;
        ["line names the own radio", _line param [6, ""], [_ownRadio] call acre_api_fnc_getDisplayName] call autotest_fnc_checkEqual;
        private _pttIndex = ([] call acre_api_fnc_getMultiPushToTalkAssignment) find _ownRadio;
        ["line names the PTT key", _line param [5, ""], ["", format ["PTT %1", _pttIndex + 1]] select (_pttIndex >= 0 && _pttIndex < 3)] call autotest_fnc_checkEqual;
        ["line has a radio picture", (_line param [0, ""]) isNotEqualTo "", _line] call autotest_fnc_check;
        private _ch = [_ownRadio] call acre_api_fnc_getRadioChannel;
        ["PRC-343 channel as on the radio: block and channel", _line param [4, ""], format ["B%1 - CH%2", floor ((_ch - 1) / 16) + 1, (_ch - 1) % 16 + 1]] call autotest_fnc_checkEqual;

        acrex_babel_feedback_set_radioHudName = false;
        call acrex_babel_feedback_fnc_updateRadioHud;
        ["radio name switched off", (acrex_babel_feedback_radioHudState param [0, []]) param [6, "x"], ""] call autotest_fnc_checkEqual;

        // the two switches are independent
        private _enabled = acrex_babel_feedback_set_enabled;
        acrex_babel_feedback_set_enabled = false;
        ["speaker icons off: the radio line stays", call acrex_babel_feedback_fnc_updateRadioHud, 1] call autotest_fnc_checkEqual;
        acrex_babel_feedback_set_enabled = _enabled;

        private _hud = shownHUD;
        showHUD false;
        ["game HUD hidden: no line", call acrex_babel_feedback_fnc_updateRadioHud, 0] call autotest_fnc_checkEqual;
        showHUD _hud;
        ["game HUD back: line back", call acrex_babel_feedback_fnc_updateRadioHud, 1] call autotest_fnc_checkEqual;

        private _ctrls = uiNamespace getVariable ["acrex_babel_feedback_radioHudCtrls", []];
        ["line shown on the mission display", ctrlShown ((_ctrls param [0, [controlNull]]) select 0)] call autotest_fnc_check;

        ["ru"] call acre_api_fnc_babelSetSpeakingLanguage;
        ["no line in my own language", call acrex_babel_feedback_fnc_updateRadioHud, 0] call autotest_fnc_checkEqual;
        ["en"] call acre_api_fnc_babelSetSpeakingLanguage;

        _speaker setVariable ["acre_sys_core_languageId", ["pashtu"] call acre_api_fnc_babelGetLanguageId];
        call acrex_babel_feedback_fnc_updateRadioHud;
        ["unknown language shown as ?", (acrex_babel_feedback_radioHudState param [0, []]) param [1, ""], "?"] call autotest_fnc_checkEqual;

        acrex_babel_feedback_set_radioHud = false;
        ["setting off: no line", call acrex_babel_feedback_fnc_updateRadioHud, 0] call autotest_fnc_checkEqual;
        acrex_babel_feedback_set_radioHud = true;

        ["acre_remoteStoppedSpeaking", [_speaker]] call CBA_fnc_localEvent;
        // the linger time runs on mission time, which crawls while the game loads (e.g. ACE terrain init) - wait generously in real time
        private _gone = [{ call acrex_babel_feedback_fnc_updateRadioHud; acrex_babel_feedback_radioTransmissions isEqualTo [] }, 30] call autotest_fnc_waitFor;
        ["dropped after the linger time", _gone] call autotest_fnc_check;
        ["no line left", call acrex_babel_feedback_fnc_updateRadioHud, 0] call autotest_fnc_checkEqual;
        ["line hidden on the mission display", ctrlShown ((_ctrls param [0, [controlNull]]) select 0), false] call autotest_fnc_checkEqual;

        // two own radios receive the same transmission: one line each, both in the speaker's language
        acrex_babel_feedback_radioTransmissions = [[_speaker, "", [_ownRadio, _ownRadio], CBA_missionTime + 60]];
        ["two receiving radios: two lines", call acrex_babel_feedback_fnc_updateRadioHud, 2] call autotest_fnc_checkEqual;
        private _tops = [0, 1] apply { (ctrlPosition ((_ctrls select _x) select 0)) select 1 };
        ["second line below the first", (_tops select 1) > (_tops select 0), _tops] call autotest_fnc_check;

        // one of them ends: the first line keeps its place
        acrex_babel_feedback_radioTransmissions = [[_speaker, "", [_ownRadio], CBA_missionTime + 60]];
        call acrex_babel_feedback_fnc_updateRadioHud;
        ["first line keeps its place", (ctrlPosition ((_ctrls select 0) select 0)) select 1, _tops select 0] call autotest_fnc_checkEqual;
        acrex_babel_feedback_radioTransmissions = [];
        call acrex_babel_feedback_fnc_updateRadioHud;

        // radio this client has no data for, as while joining: no line. A script error inside ACRE fails the test as well
        ["acre_remoteStartedSpeaking", [_speaker, 1, "ACRE_PRC343_ID_9999"]] call CBA_fnc_localEvent;
        private _unknown = acrex_babel_feedback_radioTransmissions param [acrex_babel_feedback_radioTransmissions findIf { (_x select 0) isEqualTo _speaker }, []];
        ["unknown radio: no receiving radio", _unknown param [2, "not listed"], []] call autotest_fnc_checkEqual;
        ["unknown radio: no line", call acrex_babel_feedback_fnc_updateRadioHud, 0] call autotest_fnc_checkEqual;
        ["acre_remoteStoppedSpeaking", [_speaker]] call CBA_fnc_localEvent;

        // restore
        acrex_babel_feedback_set_radioHud = _radioHud;
        acrex_babel_feedback_set_radioHudName = _radioHudName;
        if (_hadRadios isEqualTo []) then { player removeItem "ACRE_PRC343"; { player removeItem _x } forEach ([] call acre_api_fnc_getCurrentRadioList) };
        ["acre_remoteStoppedSpeaking", [_zeus]] call CBA_fnc_localEvent;
        { deleteVehicle _x } forEach [_speaker, _zeus];
    }, 60],

    ["Line of sight: no icon through a wall, people in between don't hide it", {
        private _sightSetting = acrex_babel_feedback_set_lineOfSight;
        private _range = acrex_babel_feedback_set_range;
        acrex_babel_feedback_set_lineOfSight = true;
        acrex_babel_feedback_set_range = 30;
        ["en", "ru"] call acre_api_fnc_babelSetSpokenLanguages;
        ["en"] call acre_api_fnc_babelSetSpeakingLanguage;

        private _group = createGroup [civilian, true];
        private _speaker = _group createUnit ["C_man_1", player getRelPos [12, 0], [], 0, "CAN_COLLIDE"];
        _speaker disableAI "MOVE";
        _speaker setVariable ["acre_sys_core_languageId", ["ru"] call acre_api_fnc_babelGetLanguageId];
        _speaker setVariable ["acrex_babel_feedback_voiceScale", 0.7];
        ["acre_remoteStartedSpeaking", [_speaker, 0, ""]] call CBA_fnc_localEvent;

        // called every 0.05 s by waitFor, on top of the draw handler - fades in and out meanwhile
        private _hasIcon = { (call acrex_babel_feedback_fnc_getIcons) isNotEqualTo [] };
        private _noIcon  = { (call acrex_babel_feedback_fnc_getIcons) isEqualTo [] };
        ["clear view: icon", [_hasIcon, 5] call autotest_fnc_waitFor] call autotest_fnc_check;

        private _bystander = _group createUnit ["C_man_1", player getRelPos [6, 0], [], 0, "CAN_COLLIDE"];
        _bystander disableAI "MOVE";
        uiSleep 1.5;
        ["person in between: icon stays", call _hasIcon] call autotest_fnc_check;
        deleteVehicle _bystander;

        private _wall = createVehicle ["Land_CncWall4_F", player getRelPos [8, 0], [], 0, "CAN_COLLIDE"];
        _wall setDir getDir player;
        ["wall in between: icon gone", [_noIcon, 5] call autotest_fnc_waitFor] call autotest_fnc_check;

        acrex_babel_feedback_set_lineOfSight = false;
        ["setting off: icon through the wall", call _hasIcon] call autotest_fnc_check;
        acrex_babel_feedback_set_lineOfSight = true;

        deleteVehicle _wall;
        ["wall removed: icon back", [_hasIcon, 5] call autotest_fnc_waitFor] call autotest_fnc_check;

        // restore
        acrex_babel_feedback_set_lineOfSight = _sightSetting;
        acrex_babel_feedback_set_range = _range;
        ["acre_remoteStoppedSpeaking", [_speaker]] call CBA_fnc_localEvent;
        deleteVehicle _speaker;
    }, 60],

    ["Icon scale: other screens, interface sizes and fields of view", {
        // [name, getResolution of that screen, expected factors] - icon and text were measured in game on these screens
        {
            _x params ["_name", "_resolution", "_expected"];
            private _scale = [_resolution] call acrex_babel_feedback_fnc_getIconScale;
            [_name, vectorMagnitude (_scale vectorDiff _expected) < 0.002, _scale] call autotest_fnc_check;
        } forEach [
            ["16:9, interface very large", [960, 540, 720, 540, 1.77778, 1, 0.75, 1.33333, false, 0.8], [1, 1, 1]],
            ["16:9, interface very small", [1920, 1080, 677, 508, 1.77778, 0.47, 0.75, 1.33333, false, 0.8], [1, 1, 0.47]],
            ["5:4, interface large", [1280, 1024, 1161, 870, 1.25, 0.85, 0.75, 0.9375, false, 0.8], [1, 1, 0.85]],
            ["16:9, wide field of view", [1920, 1080, 792, 594, 1.77778, 0.55, 1, 1.77778, false, 0.8], [1.33333, 1.33333, 0.55]],
            ["wider than the field of view fits", [3424, 1392, 1021, 766, 2.38889, 0.55, 0.75, 1.79167, false, 0.8], [0.97120, 1, 0.55]]
        ];
    }]
]
