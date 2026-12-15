// Babel feedback demo. You speak en + ru (current: en). Runs once through the scenes (babeldemo_sceneTime each), then closes the game.
// The scenes can also be started by hand from the action menu (mouse wheel).
//
// Scene "Languages" - AI speakers in front of you:
//   name          language   volume    distance   expected icon
//   EN near       en         normal     6 m       none (same language as yours)
//   RU near       ru         normal     6 m       "RU" (known)
//   PASHTU near   pashtu     normal    10 m       "?" (unknown)
//   RU whisper    ru         whisper   12 m       none (out of whisper range ~4 m)
//   RU mid        ru         normal    22 m       "RU", fading (fade starts at 15 m)
//   RU shout      ru         shout     45 m       "RU", faded (shout range ~56 m)
//
// Scene "Volumes" - three rows at 8, 16 and 28 m, each row left to right: ACRE's five volume steps,
// whisper / quiet / normal / loud / shout (curve scale 0.1 / 0.4 / 0.7 / 1.0 / 1.3), all speaking ru.
//
// The automatic switching runs each scene with three setting presets in turn (A subtle, B default,
// C strong - see babeldemo_presets); a hint names the current one. Applied locally, demo only.
// After the presets you speak ru for 8 s (babeldemo_holdTime, pretended speaking): ACRE's language box is highlighted (own-language reminder).
// Then the radio scene, 8 s per look (text style, backdrop, white text): radio lines on the left (see babeldemo_fnc_sceneRadio).
//
// Switch your own language with ACRE's babel key (default: Right Alt).
// Tune the layout live in the debug console (Esc):
//   acrex_babel_feedback_textOffsetY = -0.026;
//   acrex_babel_feedback_textSize    = 0.03;
//   acrex_babel_feedback_iconHeight  = 0.45;
// Slower switching: babeldemo_sceneTime = 5;
// The demo runs once and closes the game. To stay in the game afterwards (debug console, before the end):
//   uiNamespace setVariable ["babeldemo_keepOpen", true];

// seconds per scene and preset, and for the own-language and radio phases
babeldemo_sceneTime = 1;
babeldemo_holdTime  = 8;

babeldemo_units = [];

babeldemo_fnc_spawn = {
    params ["_speakers"];

    { deleteVehicle _x } forEach babeldemo_units;
    babeldemo_units = [];

    private _group = createGroup [civilian, true];
    {
        _x params ["_name", "_languageKey", "_voiceScale", "_distance", "_angle"];

        private _unit = _group createUnit ["C_man_1", player getRelPos [_distance, _angle], [], 0, "CAN_COLLIDE"];
        _unit disableAI "MOVE";
        _unit disableAI "PATH";
        _unit setDir (_unit getDir player);
        _unit setName _name;

        _unit setVariable ["acre_sys_core_languageId", [_languageKey] call acre_api_fnc_babelGetLanguageId];
        _unit setVariable ["acrex_babel_feedback_voiceScale", _voiceScale];

        // what ACRE raises when a remote player starts speaking - never stopped, so the icon stays
        ["acre_remoteStartedSpeaking", [_unit, 0, ""]] call CBA_fnc_localEvent;
        babeldemo_units pushBack _unit;
    } forEach _speakers;
};

babeldemo_fnc_sceneLanguages = {
    [[
        ["EN near",     "en",     0.7,  6, -25],
        ["RU near",     "ru",     0.7,  6,  25],
        ["PASHTU near", "pashtu", 0.7, 10,   0],
        ["RU whisper",  "ru",     0.1, 12, -15],
        ["RU mid",      "ru",     0.7, 22,  10],
        ["RU shout",    "ru",     1.3, 45,  -5]
    ]] call babeldemo_fnc_spawn;
    systemChat "Scene Languages: EN near (left), RU near (right), PASHTU (middle), RU whisper / mid / shout further back.";
};

babeldemo_fnc_sceneVolumes = {
    private _speakers = [];
    {
        _x params ["_distance", "_spread"];
        {
            _x params ["_name", "_scale"];
            _speakers pushBack [format ["%1 %2m", _name, _distance], "ru", _scale, _distance, (_forEachIndex - 2) * _spread];
        } forEach [
            ["Whisper", 0.1],
            ["Quiet",   0.4],
            ["Normal",  0.7],
            ["Loud",    1.0],
            ["Shout",   1.3]
        ];
    } forEach [
        [8,  14],
        [16, 9],
        [28, 6]
    ];
    [_speakers] call babeldemo_fnc_spawn;
    systemChat "Scene Volumes: rows at 8 / 16 / 28 m, left to right: whisper, quiet, normal, loud, shout.";
};

// Scene "Radio" - one speaker 400 m behind you per ACRE radio type, each transmitting on one of your radios,
// languages alternating ru (known) / pashtu (unknown): one line per radio on the left.
// Your radios: AN/PRC-343 on block 1 channel 16 ("B1 - CH16"), some on the left or right ear, the first three on PTT 1-3.
babeldemo_radioTypes = ["ACRE_PRC343", "ACRE_PRC148", "ACRE_PRC152", "ACRE_PRC117F", "ACRE_PRC77", "ACRE_SEM52SL", "ACRE_SEM70", "ACRE_BF888S"];

// radio id of the player's radio of a type, "" if none (acre_api_fnc_getRadioByType returns nil then)
babeldemo_fnc_radioOf = {
    private _id = [_this] call acre_api_fnc_getRadioByType;
    if (isNil "_id") then { "" } else { _id }
};

babeldemo_fnc_sceneRadio = {
    // a backpack that holds every radio (setMaxLoad, as Immersive Cigs' propaganda addon does); ACRE gives each radio an id a moment later
    if (backpack player isEqualTo "") then { player addBackpack "B_Carryall_cbr" };
    (backpackContainer player) setMaxLoad 2000;
    {
        if ((_x call babeldemo_fnc_radioOf) isEqualTo "") then { player addItemToBackpack _x };
    } forEach babeldemo_radioTypes;
    private _end = diag_tickTime + 20;
    waitUntil { ({ (_x call babeldemo_fnc_radioOf) isNotEqualTo "" } count babeldemo_radioTypes) == count babeldemo_radioTypes || { diag_tickTime > _end } };

    private _radios = (babeldemo_radioTypes apply { _x call babeldemo_fnc_radioOf }) select { _x isNotEqualTo "" };
    private _missing = babeldemo_radioTypes select { (_x call babeldemo_fnc_radioOf) isEqualTo "" };
    if (_missing isNotEqualTo []) then {
        systemChat format ["Scene Radio: no radio id for %1.", _missing];
        diag_log text format ["[ BABELDEMO ] no radio id for %1 - backpack %2, load %3", _missing, backpack player, loadBackpack player];
    };

    // a channel of its own for every radio: radios of the same family (148, 152, 117F) share frequencies
    // per channel and would also receive each other's speaker
    { [_x, _forEachIndex + 1] call acre_api_fnc_setRadioChannel } forEach _radios;

    // PRC-343 on block 1 channel 16, PRC-148 left ear, PRC-152 right ear, PTT 1-3 on the first three
    private _343 = "ACRE_PRC343" call babeldemo_fnc_radioOf;
    if (_343 isNotEqualTo "") then { [_343, 16] call acre_api_fnc_setRadioChannel };
    {
        _x params ["_type", "_ear"];
        private _radio = _type call babeldemo_fnc_radioOf;
        if (_radio isNotEqualTo "") then { [_radio, _ear] call acre_api_fnc_setRadioSpatial };
    } forEach [["ACRE_PRC148", "LEFT"], ["ACRE_PRC152", "RIGHT"]];
    [_radios select [0, 3]] call acre_api_fnc_setMultiPushToTalkAssignment;

    // one speaker per radio, ru and pashtu alternating
    private _speakers = [];
    {
        _speakers pushBack [format ["Radio %1", [_x] call acre_api_fnc_getDisplayName], ["ru", "pashtu"] select (_forEachIndex % 2), 0.7, 400, 160 + 5 * _forEachIndex];
    } forEach _radios;
    [_speakers] call babeldemo_fnc_spawn;

    // babeldemo_fnc_spawn raised direct speech - switch each to radio on its radio of the player
    {
        ["acre_remoteStoppedSpeaking", [_x]] call CBA_fnc_localEvent;
        ["acre_remoteStartedSpeaking", [_x, 1, _radios select _forEachIndex]] call CBA_fnc_localEvent;
    } forEach babeldemo_units;

    hintSilent "Scene Radio\none speaker per radio type 400 m behind you: one line per radio on the left";
    systemChat format ["Scene Radio: %1 radios, ru and pashtu alternating.", count _radios];
};

// setting presets, applied locally for this demo only:
// [name, iconSize, alphaMin, alphaMax, sizeWhisper, sizeShout, sizeEdge]
babeldemo_presets = [
    ["A - Subtle",   1.0,  0,    0.6, 0.8, 1.2, 0.6],
    ["B - Default",  1.25, 0,    0.8, 0.6, 1.4, 0.4],
    ["C - Strong",   1.6,  0.25, 1.0, 0.4, 2.0, 0.3]
];

babeldemo_fnc_preset = {
    params ["_name", "_iconSize", "_alphaMin", "_alphaMax", "_sizeWhisper", "_sizeShout", "_sizeEdge"];
    acrex_babel_feedback_set_iconSize    = _iconSize;
    acrex_babel_feedback_set_alphaMin    = _alphaMin;
    acrex_babel_feedback_set_alphaMax    = _alphaMax;
    acrex_babel_feedback_set_sizeWhisper = _sizeWhisper;
    acrex_babel_feedback_set_sizeShout   = _sizeShout;
    acrex_babel_feedback_set_sizeEdge    = _sizeEdge;
    hintSilent format [
        "Preset %1\nsize %2 | visibility %3-%4%8\nwhisper %5x | shout %6x | edge %7%8",
        _name, _iconSize, round (_alphaMin * 100), round (_alphaMax * 100), _sizeWhisper, _sizeShout, round (_sizeEdge * 100), "%"
    ];
};

// hemtt launch starts the mission once on its own before the editor's preview - run only in the preview
if !(is3DENPreview) exitWith {};

[] spawn {
    waitUntil { !isNull player && { !isNil "acrex_babel_feedback_speakers" } && { missionNamespace getVariable ["cba_settings_ready", false] } };

    if ((missionNamespace getVariable ["acre_sys_core_languages", []]) isEqualTo []) then {
        ["en", "English"] call acre_api_fnc_babelAddLanguageType;
        ["ru", "Russian"] call acre_api_fnc_babelAddLanguageType;
        ["pashtu", "Pashtu"] call acre_api_fnc_babelAddLanguageType;
    };
    ["en", "ru"] call acre_api_fnc_babelSetSpokenLanguages;

    // scenes by hand, e.g. with babeldemo_keepOpen after the run
    player addAction ["Babel demo: scene Languages", { call babeldemo_fnc_sceneLanguages }];
    player addAction ["Babel demo: scene Volumes",   { call babeldemo_fnc_sceneVolumes }];
    player addAction ["Babel demo: scene Radio",     { [] spawn babeldemo_fnc_sceneRadio }];

    // own-language reminder: without TeamSpeak there is no real speaking, so pretend with ACRE's events
    player addAction ["Babel demo: pretend I speak (on/off)", {
        if (acrex_babel_feedback_selfSpeaking) then {
            ["acre_stoppedSpeaking", [player, false]] call CBA_fnc_localEvent;
        } else {
            ["acre_startedSpeaking", [player, false, "", 0]] call CBA_fnc_localEvent;
        };
    }];

    systemChat "Babel demo: you speak en + ru (now en). Runs once, then the game closes.";

    // one run: both scenes with each preset, own-language reminder, radio - then quit
    // (no screenshot command here: it leaves out drawIcon3D icons; "[ BABELDEMO ]" lines in the RPT mark the phases)
    {
        _x call babeldemo_fnc_preset;
        diag_log text format ["[ BABELDEMO ] preset %1", _x select 0];
        call babeldemo_fnc_sceneLanguages;
        uiSleep babeldemo_sceneTime;
        call babeldemo_fnc_sceneVolumes;
        uiSleep babeldemo_sceneTime;
    } forEach babeldemo_presets;

    // own-language reminder: speak ru (not the first language), then back to en
    diag_log text "[ BABELDEMO ] own language";
    hintSilent "Own language reminder\nnow speaking RU - ACRE's language box is highlighted";
    ["ru"] call acre_api_fnc_babelSetSpeakingLanguage;
    ["acre_startedSpeaking", [player, false, "", 0]] call CBA_fnc_localEvent;
    uiSleep babeldemo_holdTime;
    ["acre_stoppedSpeaking", [player, false]] call CBA_fnc_localEvent;
    ["en"] call acre_api_fnc_babelSetSpeakingLanguage;

    call babeldemo_fnc_sceneRadio;

    // radio line looks: text style, backdrop, text color - babeldemo_holdTime each, then back to the settings
    private _style    = acrex_babel_feedback_set_radioHudTextStyle;
    private _color    = acrex_babel_feedback_set_colorBase;
    private _backdrop = acrex_babel_feedback_set_radioHudBackdrop;
    private _headsetOutline = acrex_babel_feedback_set_radioHudHeadsetOutline;
    {
        _x params ["_name", "_styleValue", "_backdropValue", "_colorValue", ["_outlineValue", false]];
        acrex_babel_feedback_set_radioHudHeadsetOutline = _outlineValue;
        acrex_babel_feedback_set_radioHudTextStyle = _styleValue;
        acrex_babel_feedback_set_radioHudBackdrop  = _backdropValue;
        acrex_babel_feedback_set_colorBase = _colorValue;
        hintSilent format ["Scene Radio\nlook: %1", _name];
        diag_log text format ["[ BABELDEMO ] radio look %1", _name];
        uiSleep babeldemo_holdTime;
    } forEach [
        ["thin outline (default)",  2, false, _color],
        ["thick outline",           3, false, _color],
        ["shadow",                  1, false, _color],
        ["thin outline + backdrop", 2, true, _color],
        ["white base color",        2, false, [1, 1, 1, 1]],
        ["headset with outline",    2, false, _color, true]
    ];
    acrex_babel_feedback_set_radioHudHeadsetOutline = _headsetOutline;
    acrex_babel_feedback_set_radioHudTextStyle = _style;
    acrex_babel_feedback_set_colorBase = _color;
    acrex_babel_feedback_set_radioHudBackdrop  = _backdrop;

    diag_log text "[ BABELDEMO ] done";
    if (uiNamespace getVariable ["babeldemo_keepOpen", false]) exitWith {
        systemChat "Babel demo: done - the game stays open (babeldemo_keepOpen).";
    };
    // flag for init3DEN.sqf: the editor quits the game once the preview has ended
    uiNamespace setVariable ["babeldemo_done", true];
    endMission "END1";
};
