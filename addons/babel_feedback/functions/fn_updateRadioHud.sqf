#include "..\script_component.hpp"

/*
* Author: Zorn
* Radio HUD: one line per own radio that receives a transmission in a language other than mine,
* on the left side of the screen, without a background:
*   <radio picture> <speech bubble with the language> <headset: ear> <channel> <PTT key> <radio name>
* Each element can be switched off in the CBA settings. The channel reads as the radio itself shows it
* (ACRE's channel description): PRC-343 "B1 - CH16" (block, channel), PRC-148 "G01 - <channel label>",
* the PRC-77 (no channels) its frequency, "45.00 MHz".
* The bubble looks like the speaker icon (known / unknown colours, abbreviation or "?").
* The speaker's name is not shown - ACRE does not tell who is on the radio either.
* Only rewrites the controls when the shown lines change.
*
* Arguments:
* None
*
* Return Value:
* Number of shown lines <NUMBER>
*
* Example:
* [{ call acrex_babel_feedback_fnc_updateRadioHud }, 0.1] call CBA_fnc_addPerFrameHandler;
*
* Public: No
*/

// drop transmissions that ended (after the linger time) or whose unit is gone
GVAR(radioTransmissions) = GVAR(radioTransmissions) select {
    _x params ["_unit", "", "", "_until"];
    !isNull _unit && { _until < 0 || { _until > CBA_missionTime } }
};

private _lines = [];

if (SET(radioHud) && { SET(enabled) } && { (missionNamespace getVariable [ACRE_LANGUAGES, []]) isNotEqualTo [] }) then {
    private _ownLanguage    = call acre_api_fnc_babelGetSpeakingLanguageId;
    private _knownLanguages = missionNamespace getVariable ["ACRE_SPOKEN_LANGUAGES", []];
    private _pttRadios      = [] call acre_api_fnc_getMultiPushToTalkAssignment;

    {
        _x params ["_unit", "", "_receivers"];
        private _languageId = _unit getVariable [ACRE_UNIT_LANGUAGE_ID, 0];
        if (_languageId == _ownLanguage) then { continue };

        private _isKnown = _languageId in _knownLanguages;
        private _bubbleText = ["?", [_languageId] call FUNC(getAbbreviation)] select (_isKnown || { SET(showUnknownName) });

        {
            if (count _lines >= RADIO_HUD_MAX) then { break };

            // every element can be switched off in the settings - "" then
            private _picture = "";
            if (SET(radioHudIcon)) then {
                _picture = getText (configFile >> "CfgWeapons" >> _x >> "picture");
                if (_picture isEqualTo "") then { _picture = RADIO_HUD_ICON };
            };

            // ear: "LEFT", "RIGHT" or "CENTER" (stereo) - shown as a headset with the ear's half lit
            private _ear = ["", toUpper ([_x] call acre_api_fnc_getRadioSpatial)] select SET(radioHudEar);

            // channel as the radio itself shows it: ACRE's own channel description (the text of its transmit hint),
            // shortened - "Block 1 - Channel 16" -> "B1 - CH16", PRC-148 "G01 - <channel label>", PRC-152/117F "03 - <channel name>",
            // PRC-77 "Frequency: 45.00 MHz" -> "45.00 MHz"; ACRE internal, so a radio without one falls back to "Ch 3"
            private _channelText = "";
            if (SET(radioHudChannel)) then {
                private _description = [_x, "getChannelDescription"] call acre_sys_data_fnc_dataEvent;
                _channelText = if (isNil "_description" || {!(_description isEqualType "")} || {_description == ""}) then {
                    format ["%1 %2", LLSTRING(radioHud_channel), [_x] call acre_api_fnc_getRadioChannel]
                } else {
                    {
                        _description = [_description, _x select 0, _x select 1] call CBA_fnc_replace;
                    } forEach [["Frequency: ", ""], ["Block ", "B"], ["Channel ", "CH"], [" -- Network ID ", " NET "]];
                    _description
                };
            };

            // PTT key 1-3, "" if the radio is not on one of them
            private _ptt = "";
            if (SET(radioHudPtt)) then {
                private _pttIndex = (_pttRadios select [0, 3]) find _x;
                if (_pttIndex >= 0) then { _ptt = format ["%1 %2", LLSTRING(radioHud_ptt), _pttIndex + 1] };
            };

            _lines pushBack [
                _picture,
                [_bubbleText, ""] select !SET(radioHudLanguage),
                _isKnown,
                _ear,
                _channelText,
                _ptt,
                ["", [_x] call acre_api_fnc_getDisplayName] select SET(radioHudName)
            ];
        } forEach _receivers;

        if (count _lines >= RADIO_HUD_MAX) then { break };
    } forEach GVAR(radioTransmissions);
};

// look settings - a change redraws the lines too
private _look = [
    SET(radioHudTextStyle), SET(radioHudBackdrop), SET(radioHudHeadsetOutline), SET(colorBase), SET(colorContrast)
];
if (_lines isEqualTo GVAR(radioHudState) && { _look isEqualTo GVAR(radioHudLook) }) exitWith { count _lines };
GVAR(radioHudState) = _lines;
GVAR(radioHudLook)  = _look;

private _display = findDisplay 46;
if (isNull _display) exitWith { 0 };

// controls per line: [radio picture, bubble picture, bubble text, info text, outline copies, [backdrop],
// headset (outline, whole headset, lit half)]
// created on first use (and again for a new display); created back to front: backdrop, outline, the rest
private _ctrls = uiNamespace getVariable [QGVAR(radioHudCtrls), []];
if (_ctrls isNotEqualTo [] && { isNull ((_ctrls select 0) select 0) }) then { _ctrls = [] };
while { count _ctrls < RADIO_HUD_MAX } do {
    private _strips   = [_display ctrlCreate ["RscPicture", -1]];
    private _outlines = [];
    for "_i" from 1 to 4 do { _outlines pushBack (_display ctrlCreate ["RscStructuredText", -1]) };
    private _headset = [
        _display ctrlCreate ["RscPicture", -1],
        _display ctrlCreate ["RscPicture", -1],
        _display ctrlCreate ["RscPicture", -1]
    ];
    private _line = [
        _display ctrlCreate ["RscPicture", -1],
        _display ctrlCreate ["RscPicture", -1],
        _display ctrlCreate ["RscStructuredText", -1],
        _display ctrlCreate ["RscStructuredText", -1],
        _outlines,
        _strips,
        _headset
    ];
    { _x ctrlEnable false } forEach ((_line select [0, 4]) + _outlines + _strips + _headset);
    _ctrls pushBack _line;
};
uiNamespace setVariable [QGVAR(radioHudCtrls), _ctrls];

// layout: sizes as share of the screen height, so the icons stay square on wide screens
private _unitW   = safeZoneH * pixelW / pixelH;
private _h       = GVAR(radioHudHeight) * safeZoneH;
private _iconW   = GVAR(radioHudHeight) * _unitW;
private _gap     = 0.25 * _iconW;
private _lineGap = 0.2 * _h;
private _posX    = safeZoneX + GVAR(radioHudX) * safeZoneW;
// fixed top edge: the list grows downwards, a new line never moves the lines above it
private _top     = safeZoneY + GVAR(radioHudY) * safeZoneH;
private _textW   = GVAR(radioHudWidth) * _unitW;
private _headsetW = _iconW * GVAR(radioHudHeadsetSize);
private _headsetH = _h * GVAR(radioHudHeadsetSize);

// info text: color, and style - 0 plain, 1 shadow, 2 Arma's thin outline, 3 thick outline (4 dark copies behind it)
private _infoColor = SET(colorBase) call BIS_fnc_colorRGBAtoHTML;
private _style     = SET(radioHudTextStyle);
private _shadow    = [0, 1, 2, 2] select _style;
private _outlineOffsets = [[-1, -1], [1, -1], [-1, 1], [1, 1]] apply { [(_x select 0) * 1.5 * pixelW, (_x select 1) * 1.5 * pixelH] };

// [bubble, text] colors - index 0: unknown language, 1: known language
private _colors = [
    [SET(colorContrast), SET(colorBase)],
    [SET(colorBase),     SET(colorContrast)]
];

{
    _x params ["_radioCtrl", "_bubbleCtrl", "_bubbleTextCtrl", "_infoCtrl", "_outlineCtrls", "_stripCtrls", "_headsetCtrls"];
    private _show = _forEachIndex < count _lines;
    { _x ctrlShow _show } forEach ([_radioCtrl, _bubbleCtrl, _bubbleTextCtrl, _infoCtrl] + _outlineCtrls + _stripCtrls + _headsetCtrls);
    if (!_show) then { continue };

    (_lines select _forEachIndex) params ["_picture", "_bubbleText", "_isKnown", "_ear", "_channel", "_ptt", "_name"];
    (_colors select _isKnown) params ["_bubbleColor", "_textColor"];
    private _posY = _top + _forEachIndex * (_h + _lineGap);

    // left to right, hidden elements take no space
    private _cursor = _posX;

    _radioCtrl ctrlShow (_picture isNotEqualTo "");
    if (_picture isNotEqualTo "") then {
        _radioCtrl ctrlSetPosition [_cursor, _posY, _iconW, _h];
        _radioCtrl ctrlSetText _picture;
        _radioCtrl ctrlCommit 0;
        _cursor = _cursor + _iconW + _gap;
    };

    _bubbleCtrl ctrlShow (_bubbleText isNotEqualTo "");
    _bubbleTextCtrl ctrlShow (_bubbleText isNotEqualTo "");
    if (_bubbleText isNotEqualTo "") then {
        _bubbleCtrl ctrlSetPosition [_cursor, _posY, _iconW, _h];
        _bubbleCtrl ctrlSetText ICON_BUBBLE;
        _bubbleCtrl ctrlSetTextColor _bubbleColor;
        _bubbleCtrl ctrlCommit 0;

        // text centred in the upper part of the bubble, above its tail
        _bubbleTextCtrl ctrlSetPosition [_cursor, _posY, _iconW, _h];
        _bubbleTextCtrl ctrlSetStructuredText parseText format [
            "<t align='center' font='%1' size='%2' color='%3'>%4</t>",
            ICON_TEXT_FONT,
            GVAR(radioHudBubbleTextSize),
            _textColor call BIS_fnc_colorRGBAtoHTML,
            _bubbleText
        ];
        _bubbleTextCtrl ctrlCommit 0;
        _bubbleTextCtrl ctrlSetPositionY (_posY + (_h * 0.85 - ctrlTextHeight _bubbleTextCtrl) / 2);
        _bubbleTextCtrl ctrlCommit 0;
        _cursor = _cursor + _iconW + _gap;
    };

    // headset: stereo fully lit; one ear: the whole headset dim, the ear's half lit on top, with a soft edge
    // dark outline behind it if the setting is on
    _headsetCtrls params ["_headsetOutline", "_headsetBase", "_headsetHalf"];
    { _x ctrlShow (_ear isNotEqualTo "") } forEach _headsetCtrls;
    if (_ear isNotEqualTo "") then {
        private _stereo = !(_ear in ["LEFT", "RIGHT"]);
        _headsetOutline ctrlShow SET(radioHudHeadsetOutline);
        _headsetHalf ctrlShow !_stereo;
        {
            _x params ["_ctrl", "_texture", "_color"];
            _ctrl ctrlSetPosition [_cursor, _posY + (_h - _headsetH) / 2, _headsetW, _headsetH];
            _ctrl ctrlSetText _texture;
            _ctrl ctrlSetTextColor _color;
            _ctrl ctrlCommit 0;
        } forEach [
            [_headsetOutline, ICON_HEADSET_OUTLINE, [0, 0, 0, 1]],
            [_headsetBase,    ICON_HEADSET,         [SET(colorContrast), SET(colorBase)] select _stereo],
            [_headsetHalf,    [ICON_HEADSET_RIGHT, ICON_HEADSET_LEFT] select (_ear == "LEFT"), SET(colorBase)]
        ];
        _cursor = _cursor + _headsetW + _gap;
    };

    // info text, vertically centred on the line
    private _info = ([_channel, _ptt, _name] select { _x isNotEqualTo "" }) joinString "   ";
    private _textFormat = "<t font='%1' size='%2' color='%3' shadow='%4'>%5</t>";
    _infoCtrl ctrlShow (_info isNotEqualTo "");
    _infoCtrl ctrlSetPosition [_cursor, _posY, _textW, _h];
    _infoCtrl ctrlSetStructuredText parseText format [_textFormat, ICON_TEXT_FONT, GVAR(radioHudLineSize), _infoColor, _shadow, _info];
    _infoCtrl ctrlCommit 0;
    private _infoY = _posY + (_h - ctrlTextHeight _infoCtrl) / 2;
    _infoCtrl ctrlSetPositionY _infoY;
    _infoCtrl ctrlCommit 0;

    // thick outline: the same text in black, shifted by a pixel and a half to each corner, behind the text
    {
        private _show = _style == 3 && { _info isNotEqualTo "" };
        _x ctrlShow _show;
        if (_show) then {
            (_outlineOffsets select _forEachIndex) params ["_dx", "_dy"];
            _x ctrlSetPosition [_cursor + _dx, _infoY + _dy, _textW, _h];
            _x ctrlSetStructuredText parseText format [_textFormat, ICON_TEXT_FONT, GVAR(radioHudLineSize), "#000000", 0, _info];
            _x ctrlCommit 0;
        };
    } forEach _outlineCtrls;

    // backdrop: one dark band with a soft fade to the right and soft top and bottom edges, to the end of the text
    private _lineW = (_cursor - _posX) + ([0, ctrlTextWidth _infoCtrl] select (_info isNotEqualTo "")) + 2 * _gap;
    {
        _x ctrlShow SET(radioHudBackdrop);
        if (SET(radioHudBackdrop)) then {
            _x ctrlSetPosition [_posX - _gap, _posY - _lineGap, _lineW * 1.3, _h + 2 * _lineGap];
            _x ctrlSetText ICON_BACKDROP;
            _x ctrlSetTextColor [0, 0, 0, RADIO_HUD_BACKDROP_ALPHA];
            _x ctrlCommit 0;
        };
    } forEach _stripCtrls;
} forEach _ctrls;

count _lines
