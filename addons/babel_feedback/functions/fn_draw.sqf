#include "..\script_component.hpp"

/*
* Author: Zorn
* Draw3D handler: draws a speech bubble above every nearby unit that speaks (or just spoke)
* a language other than the one the player currently speaks.
* - Known language: bubble in the "known" color with the language abbreviation.
* - Unknown language: bubble in the "unknown" color with "?" (or the abbreviation, if the setting allows it).
* The icon fades out (transparency, size or both) with distance. The range is scaled by the speaker's voice volume
* (whisper: short, shout: long), which every client publishes with FUNC(publishVoiceScale).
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

{
    private _unit = _x;
    private _languageId = _unit getVariable [ACRE_UNIT_LANGUAGE_ID, 0];
    if (_languageId == _ownLanguage) then { continue };

    private _pos = _unit modelToWorldVisual ((_unit selectionPosition ["pilot", "Memory"]) vectorAdd [0, 0, GVAR(iconHeight)]);

    // range at the speaker's voice volume - normal volume = range setting
    private _range = SET(range);
    if (SET(scaleWithVolume)) then {
        _range = _range * (_unit getVariable [QGVAR(voiceScale), VOICE_SCALE_NORMAL]) / VOICE_SCALE_NORMAL;
    };

    private _distance = _pos vectorDistance _cameraPos;
    if (_distance > _range) then { continue };
    if (worldToScreen _pos isEqualTo []) then { continue };

    // 1 up to the fade start, then down to 0 at the range
    private _fade = linearConversion [_range * SET(fadeStart), _range, _distance, 1, 0, true];

    private _alpha = [1, _fade] select _fadeAlpha;
    private _size  = SET(iconSize) * ([1, linearConversion [0, 1, _fade, ICON_MIN_SIZE, 1, true]] select _fadeSize);

    private _isKnown = _languageId in _knownLanguages;
    private _text  = ["?", [_languageId] call FUNC(getAbbreviation)] select (_isKnown || { SET(showUnknownName) });

    private _color = +([SET(colorUnknown), SET(colorKnown)] select _isKnown);
    _color set [3, (_color select 3) * _alpha];

    private _textColor = +ICON_TEXT_COLOR;
    _textColor set [3, (_textColor select 3) * _alpha];

    private _textSize   = GVAR(textSize) * _size;
    private _textOffset = GVAR(textOffsetY) * _size;

    drawIcon3D [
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
    ];
} forEach GVAR(speakers);
