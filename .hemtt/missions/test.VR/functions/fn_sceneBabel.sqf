/*
* Author: Zorn
* Builds the scene of a Babel test: AI speakers around mptest_scenePos, as in babeldemo.VR. No TeamSpeak needed: ACRE2's
* event for a remote speaker is raised by script. You speak English and Russian, Pashtu is unknown.
*
* Arguments:
* 0: Test id <STRING>
*
* Return Value:
* Scene complete <BOOL>
*
* Example:
* ["V01"] call mptest_fnc_sceneBabel;
*
* Public: No
*/

// ACRE2's voice curve scale
#define WHISPER 0.1
#define NORMAL 0.7
#define SHOUT 1.3

params ["_id"];

if ( (missionNamespace getVariable ["acre_sys_core_languages", []]) isEqualTo [] ) then {
    ["en", "English"] call acre_api_fnc_babelAddLanguageType;
    ["ru", "Russian"] call acre_api_fnc_babelAddLanguageType;
    ["pashtu", "Pashtu"] call acre_api_fnc_babelAddLanguageType;
};
["en", "ru"] call acre_api_fnc_babelSetSpokenLanguages;

private _fnc_speaker = {
    params ["_language", "_volume", "_distance", "_bearing"];
    private _unit = (createGroup [civilian, true]) createUnit ["C_man_1", mptest_scenePos getPos [_distance, _bearing], [], 0, "CAN_COLLIDE"];
    _unit disableAI "ALL";
    _unit allowDamage false;
    _unit setDir (_unit getDir mptest_scenePos);
    _unit setVariable ["acre_sys_core_languageId", [_language] call acre_api_fnc_babelGetLanguageId];
    _unit setVariable ["acrex_babel_feedback_voiceScale", _volume];
    mptest_speakers pushBack _unit;
};

// own radios: [[type, ear], ...], each on its own channel. Returns their IDs, [] when one is missing after 20 s
private _fnc_radios = {
    params ["_wanted"];
    if ( backpack player isEqualTo "" ) then { player addBackpack "B_Carryall_cbr" };
    (backpackContainer player) setMaxLoad 2000;
    private _fnc_id = { private _radio = [_this] call acre_api_fnc_getRadioByType; if ( isNil "_radio" ) then { "" } else { _radio } };
    { if ( ((_x select 0) call _fnc_id) isEqualTo "" ) then { player addItemToBackpack (_x select 0) } } forEach _wanted;
    private _end = diag_tickTime + 20;
    waitUntil { uiSleep 0.2; (_wanted findIf { ((_x select 0) call _fnc_id) isEqualTo "" }) == -1 || { diag_tickTime > _end } };
    private _radios = _wanted apply { (_x select 0) call _fnc_id };
    if ( "" in _radios ) exitWith { [] };
    {
        [_x, _forEachIndex + 1] call acre_api_fnc_setRadioChannel;
        [_x, (_wanted select _forEachIndex) select 1] call acre_api_fnc_setRadioSpatial;
    } forEach _radios;
    [_radios select [0, 3]] call acre_api_fnc_setMultiPushToTalkAssignment;
    _radios
};

private _ready = true;
private _radios = [];

switch ( _id ) do {
    // near, middle and 45 m: only a shout carries that far
    case "V01": {
        { _x call _fnc_speaker } forEach [["ru", NORMAL, 6, -15], ["pashtu", NORMAL, 8, 12], ["ru", NORMAL, 15, -9], ["ru", SHOUT, 45, 3], ["pashtu", SHOUT, 45, -3]];
    };
    case "V02": {
        { _x call _fnc_speaker } forEach [["ru", NORMAL, 8, -10], ["pashtu", NORMAL, 8, 10], ["pashtu", NORMAL, 14, -5], ["ru", NORMAL, 14, 5]];
    };
    case "V03": {
        ["ru", NORMAL, 5, 0] call _fnc_speaker;
    };
    // close together: a whisper carries about 4 m
    case "V04": {
        { _x call _fnc_speaker } forEach [["ru", WHISPER, 2.5, -35], ["ru", NORMAL, 2.5, 0], ["ru", SHOUT, 2.5, 35]];
    };
    case "V05": {
        ["ru", NORMAL, 12, 0] call _fnc_speaker;
        mptest_sceneObjects pushBack createVehicle ["Land_CncWall4_F", mptest_scenePos getPos [9, 0], [], 0, "CAN_COLLIDE"];
    };
    // walls on all four sides: the lines are at the very left, on a wide screen a single wall ends before that.
    // The action menu changes their colour. A panel is only visible from its front, so there are two of each, back to back
    case "V06": {
        {
            private _bearing = _x;
            {
                private _panel = createVehicle ["UserTexture10m_F", mptest_scenePos, [], 0, "CAN_COLLIDE"];
                private _pos = mptest_scenePos getPos [5, _bearing];
                // its lower edge on the ground
                _pos set [2, -(((boundingBoxReal _panel) select 0) select 2)];
                _panel setDir (_bearing + _x);
                _panel setPosATL _pos;
                mptest_sceneObjects pushBack _panel;
            } forEach [0, 180];
        } forEach [0, 90, 180, 270];
        mptest_wallColour = -1;
        call mptest_fnc_wallColour;
        mptest_wallAction = player addAction [localize "STR_mptest_ui_wallColour", { call mptest_fnc_wallColour }, nil, 6, true, true, "", "mptest_scene isEqualTo 'V06'"];
        _radios = [[["ACRE_PRC152", "CENTER"], ["ACRE_PRC148", "LEFT"]]] call _fnc_radios;
        _ready = _radios isNotEqualTo [];
    };
    case "V07": {
        _radios = [[["ACRE_PRC343", "LEFT"], ["ACRE_PRC152", "RIGHT"], ["ACRE_PRC148", "CENTER"], ["ACRE_PRC117F", "CENTER"]]] call _fnc_radios;
        _ready = _radios isNotEqualTo [];
    };
    // two bubbles in front and two lines on the left
    case "V08": {
        { _x call _fnc_speaker } forEach [["ru", NORMAL, 6, -10], ["pashtu", NORMAL, 6, 10]];
        _radios = [[["ACRE_PRC152", "CENTER"], ["ACRE_PRC148", "LEFT"]]] call _fnc_radios;
        _ready = _radios isNotEqualTo [];
    };
    default { _ready = false };
};

// radio: one speaker 400 m away per own radio, Russian and Pashtu in turn
private _speech = mptest_speakers apply { [_x, 0, ""] };
{
    [["ru", "pashtu"] select (_forEachIndex % 2), NORMAL, 400, 5 * _forEachIndex] call _fnc_speaker;
    _speech pushBack [mptest_speakers select -1, 1, _x];
} forEach _radios;

// the addon drops a speaker after two minutes without news: raise the events again every minute while the scene stands
[_speech] spawn {
    params ["_speech"];
    private _first = (_speech param [0, [objNull]]) select 0;
    while { !isNull _first } do {
        { ["acre_remoteStartedSpeaking", _x] call CBA_fnc_localEvent } forEach _speech;
        private _end = diag_tickTime + 60;
        waitUntil { uiSleep 1; isNull _first || { diag_tickTime > _end } };
    };
};

_ready
