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
    }],

    ["Own language reminder: ACRE's language box highlighted only while speaking another language", {
        private _reminder = acrex_babel_feedback_set_reminder;
        private _persist  = acre_sys_list_LanguageHintPersist;
        private _inBuffer = { (acre_sys_list_hintBuffer findIf { _x isNotEqualTo [] && { (_x select 0) == "acre_cycleLanguage" } }) != -1 };
        private _speak = {
            params ["_on"];
            if (_on) then {
                ["acre_startedSpeaking", [player, false, "", 0]] call CBA_fnc_localEvent;
            } else {
                ["acre_stoppedSpeaking", [player, false]] call CBA_fnc_localEvent;
            };
            call acrex_babel_feedback_fnc_updateReminder
        };

        // spoken: en (first) + ru
        ["en", "ru"] call acre_api_fnc_babelSetSpokenLanguages;
        ["en"] call acre_api_fnc_babelSetSpeakingLanguage;
        acrex_babel_feedback_set_reminder = true;
        acre_sys_list_LanguageHintPersist = true;

        ["first language, speaking: not highlighted", [true] call _speak, false] call autotest_fnc_checkEqual;
        ["speaking flag set by ACRE's event", acrex_babel_feedback_selfSpeaking] call autotest_fnc_check;

        ["ru"] call acre_api_fnc_babelSetSpeakingLanguage;
        ["other language, speaking: highlighted", call acrex_babel_feedback_fnc_updateReminder, true] call autotest_fnc_checkEqual;
        ["ACRE's language box shown", call _inBuffer] call autotest_fnc_check;

        ["stopped: not highlighted", [false] call _speak, false] call autotest_fnc_checkEqual;
        ["speaking flag cleared", acrex_babel_feedback_selfSpeaking, false] call autotest_fnc_checkEqual;
        ["ACRE keeps its box (persistent hint on)", call _inBuffer] call autotest_fnc_check;

        acre_sys_list_LanguageHintPersist = false;
        [true] call _speak;
        [false] call _speak;
        ["box hidden after speaking (persistent hint off)", call _inBuffer, false] call autotest_fnc_checkEqual;

        acrex_babel_feedback_set_reminder = false;
        ["setting off: not highlighted", [true] call _speak, false] call autotest_fnc_checkEqual;
        [false] call _speak;

        // only one language spoken: nothing to remind of
        acrex_babel_feedback_set_reminder = true;
        ["ru"] call acre_api_fnc_babelSetSpokenLanguages;
        ["single language: not highlighted", [true] call _speak, false] call autotest_fnc_checkEqual;
        [false] call _speak;

        // restore
        acrex_babel_feedback_set_reminder = _reminder;
        acre_sys_list_LanguageHintPersist = _persist;
        ["en", "ru"] call acre_api_fnc_babelSetSpokenLanguages;
        ["en"] call acre_api_fnc_babelSetSpeakingLanguage;
        call acrex_babel_feedback_fnc_updateReminder;
        ["acre_cycleLanguage"] call acre_sys_list_fnc_hideHint;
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

        // every element can be switched off
        acrex_babel_feedback_set_radioHudName = false;
        acrex_babel_feedback_set_radioHudLanguage = false;
        call acrex_babel_feedback_fnc_updateRadioHud;
        private _reduced = acrex_babel_feedback_radioHudState param [0, []];
        ["name switched off", _reduced param [6, "x"], ""] call autotest_fnc_checkEqual;
        ["bubble switched off", _reduced param [1, "x"], ""] call autotest_fnc_checkEqual;
        acrex_babel_feedback_set_radioHudName = true;
        acrex_babel_feedback_set_radioHudLanguage = true;
        call acrex_babel_feedback_fnc_updateRadioHud;

        // look settings redraw: thick outline shows the dark copies, backdrop the strips
        private _lineCtrls = (uiNamespace getVariable ["acrex_babel_feedback_radioHudCtrls", []]) param [0, []];
        private _style = acrex_babel_feedback_set_radioHudTextStyle;
        private _backdrop = acrex_babel_feedback_set_radioHudBackdrop;
        acrex_babel_feedback_set_radioHudTextStyle = 3;
        acrex_babel_feedback_set_radioHudBackdrop = true;
        call acrex_babel_feedback_fnc_updateRadioHud;
        ["thick outline shown", ctrlShown ((_lineCtrls param [4, [controlNull]]) select 0)] call autotest_fnc_check;
        ["backdrop shown", ctrlShown ((_lineCtrls param [5, [controlNull]]) select 0)] call autotest_fnc_check;
        acrex_babel_feedback_set_radioHudTextStyle = 1;
        acrex_babel_feedback_set_radioHudBackdrop = false;
        call acrex_babel_feedback_fnc_updateRadioHud;
        ["outline hidden with shadow style", ctrlShown ((_lineCtrls param [4, [controlNull]]) select 0), false] call autotest_fnc_checkEqual;
        ["backdrop hidden when off", ctrlShown ((_lineCtrls param [5, [controlNull]]) select 0), false] call autotest_fnc_checkEqual;
        acrex_babel_feedback_set_radioHudTextStyle = _style;
        acrex_babel_feedback_set_radioHudBackdrop = _backdrop;
        call acrex_babel_feedback_fnc_updateRadioHud;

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
        private _gone = [{ call acrex_babel_feedback_fnc_updateRadioHud; acrex_babel_feedback_radioTransmissions isEqualTo [] }, acrex_babel_feedback_set_lingerTime + 30] call autotest_fnc_waitFor;
        ["dropped after the linger time", _gone] call autotest_fnc_check;
        ["line hidden", call acrex_babel_feedback_fnc_updateRadioHud, 0] call autotest_fnc_checkEqual;

        // restore
        acrex_babel_feedback_set_radioHud = _radioHud;
        acrex_babel_feedback_set_radioHudName = _radioHudName;
        if (_hadRadios isEqualTo []) then { player removeItem "ACRE_PRC343"; { player removeItem _x } forEach ([] call acre_api_fnc_getCurrentRadioList) };
        ["acre_remoteStoppedSpeaking", [_zeus]] call CBA_fnc_localEvent;
        { deleteVehicle _x } forEach [_speaker, _zeus];
    }, 60]
]
