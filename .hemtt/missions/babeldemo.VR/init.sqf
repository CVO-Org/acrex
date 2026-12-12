// Babel feedback demo. You speak en + ru (current: en). Two scenes, switching every 15 s
// until you pick one in the action menu (mouse wheel).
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
//
// Switch your own language with ACRE's babel key (default: Right Alt).
// Tune the layout live in the debug console (Esc):
//   acrex_babel_feedback_textOffsetY = -0.026;
//   acrex_babel_feedback_textSize    = 0.03;
//   acrex_babel_feedback_iconHeight  = 0.45;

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

[] spawn {
    waitUntil { !isNull player && { !isNil "acrex_babel_feedback_speakers" } && { missionNamespace getVariable ["cba_settings_ready", false] } };

    if ((missionNamespace getVariable ["acre_sys_core_languages", []]) isEqualTo []) then {
        ["en", "English"] call acre_api_fnc_babelAddLanguageType;
        ["ru", "Russian"] call acre_api_fnc_babelAddLanguageType;
        ["pashtu", "Pashtu"] call acre_api_fnc_babelAddLanguageType;
    };
    ["en", "ru"] call acre_api_fnc_babelSetSpokenLanguages;

    // choosing a scene by hand stops the automatic switching
    player addAction ["Babel demo: scene Languages", { babeldemo_auto = false; call babeldemo_fnc_sceneLanguages }];
    player addAction ["Babel demo: scene Volumes",   { babeldemo_auto = false; call babeldemo_fnc_sceneVolumes }];

    systemChat "Babel demo: you speak en + ru (now en). Switch with ACRE's babel key (Right Alt). Scenes in the action menu.";

    // switch scenes every 15 s until a scene is chosen by hand, each preset in turn
    // (no screenshot command here: it leaves out drawIcon3D icons)
    babeldemo_auto = true;
    while { babeldemo_auto } do {
        {
            _x call babeldemo_fnc_preset;
            call babeldemo_fnc_sceneLanguages;
            uiSleep 15;
            if !(babeldemo_auto) exitWith {};
            call babeldemo_fnc_sceneVolumes;
            uiSleep 15;
            if !(babeldemo_auto) exitWith {};
        } forEach babeldemo_presets;
    };
};
