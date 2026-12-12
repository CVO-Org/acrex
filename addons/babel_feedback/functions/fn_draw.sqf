#include "..\script_component.hpp"

/*
* Author: Zorn
* Draw3D handler: draws a speech bubble above every nearby unit that speaks (or just spoke)
* a language other than the one the player currently speaks.
* - Known language: the language abbreviation.
* - Unknown language: "?" (or the abbreviation, if the setting allows it).
* Bubble and text colors per known / unknown language come from the settings (default: ACRE2 logo sand tones).
* The speaker's voice volume (published by every client with FUNC(publishVoiceScale)) sets:
* - the range: whisper short, shout long - the icon fades out (transparency, size or both) towards it,
* - the icon size: whisper small, shout big, also at the same distance.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* addMissionEventHandler ["Draw3D", { call acrex_babel_feedback_fnc_draw }];
*
* Public: No
*/

if (GVAR(speakers) isEqualTo []) exitWith {};

// drop units that stopped speaking longer ago than the linger time
private _now = CBA_missionTime;
GVAR(speakers) = GVAR(speakers) select {
    private _until = _x getVariable [QGVAR(speakingUntil), 0];
    alive _x && { _until < 0 || { _until > _now } }
};

if !(SET(enabled)) exitWith {};

// babel not in use
if ((missionNamespace getVariable [ACRE_LANGUAGES, []]) isEqualTo []) exitWith {};

private _ownLanguage    = call acre_api_fnc_babelGetSpeakingLanguageId;
private _knownLanguages = missionNamespace getVariable ["ACRE_SPOKEN_LANGUAGES", []];
private _cameraPos      = positionCameraToWorld [0, 0, 0];

private _fadeAlpha = SET(fadeMode) in [FADE_MODE_ALPHA, FADE_MODE_BOTH];
private _fadeSize  = SET(fadeMode) in [FADE_MODE_SIZE,  FADE_MODE_BOTH];

// [bubble, text] colors - index 0: unknown language, 1: known language
private _colors = [
    [SET(colorUnknown), SET(colorUnknownText)],
    [SET(colorKnown),   SET(colorKnownText)]
];

private _icons = [];

{
    private _unit = _x;
    private _languageId = _unit getVariable [ACRE_UNIT_LANGUAGE_ID, 0];
    if (_languageId == _ownLanguage) then { continue };

    private _pos = _unit modelToWorldVisual ((_unit selectionPosition ["pilot", "Memory"]) vectorAdd [0, 0, GVAR(iconHeight)]);

    // speaker's ACRE voice curve scale (0.1 whisper - 0.7 normal - 1.3 shout) and relative to normal
    private _voiceScale = _unit getVariable [QGVAR(voiceScale), VOICE_SCALE_NORMAL];
    private _volume = _voiceScale / VOICE_SCALE_NORMAL;

    // range at the speaker's voice volume - normal volume = range setting
    private _range = SET(range);
    if (SET(scaleWithVolume)) then {
        _range = _range * _volume;
    };

    private _distance = _pos vectorDistance _cameraPos;
    if (_distance > _range) then { continue };
    if (worldToScreen _pos isEqualTo []) then { continue };

    // 1 up to the fade start, then down to 0 at the range
    private _fade = linearConversion [_range * SET(fadeStart), _range, _distance, 1, 0, true];

    // visibility between the min (edge of the range) and max (close) setting
    private _alpha = [SET(alphaMax), linearConversion [0, 1, _fade, SET(alphaMin), SET(alphaMax), true]] select _fadeAlpha;

    private _size = SET(iconSize);
    if (_fadeSize) then {
        _size = _size * linearConversion [0, 1, _fade, SET(sizeEdge), 1, true];
    };

    // size by volume: whisper -> sizeWhisper, normal -> 1, shout -> sizeShout, linear in between
    if (SET(sizeByVolume)) then {
        _size = _size * ([
            linearConversion [VOICE_SCALE_NORMAL, VOICE_SCALE_SHOUT,   _voiceScale, 1, SET(sizeShout),   true],
            linearConversion [VOICE_SCALE_WHISPER, VOICE_SCALE_NORMAL, _voiceScale, SET(sizeWhisper), 1, true]
        ] select (_voiceScale < VOICE_SCALE_NORMAL));
    };

    private _isKnown = _languageId in _knownLanguages;
    private _text  = ["?", [_languageId] call FUNC(getAbbreviation)] select (_isKnown || { SET(showUnknownName) });

    (_colors select _isKnown) params ["_bubbleColor", "_textColor"];

    private _color = +_bubbleColor;
    _color set [3, (_color param [3, 1]) * _alpha];

    _textColor = +_textColor;
    _textColor set [3, (_textColor param [3, 1]) * _alpha];

    private _textSize   = GVAR(textSize) * _size;
    private _textOffset = GVAR(textOffsetY) * _size;

    // [distance, unique index, drawIcon3D arguments] - the index keeps sort from comparing the arguments
    _icons pushBack [_distance, _forEachIndex, [
        ICON_BUBBLE,
        [_color, _textColor],
        _pos,
        _size,
        _size,
        0,
        _text,
        0,
        _textSize,
        ICON_TEXT_FONT,
        "center",
        false,
        0,
        _textOffset
    ]];
} forEach GVAR(speakers);

// far to near, so the nearest speaker's icon is drawn on top
_icons sort false;
{ drawIcon3D (_x select 2) } forEach _icons;
