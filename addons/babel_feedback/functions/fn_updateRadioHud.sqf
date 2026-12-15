#include "..\script_component.hpp"

/*
* Author: Zorn
* Radio HUD: one line per own radio that receives a transmission in a language other than mine,
* on the left side of the screen:
*   <radio picture> <speech bubble with the language> <headset: ear> <channel> <PTT key> <radio name (setting)>
* The channel reads as the radio itself shows it (ACRE's channel description): PRC-343 "B1 - CH16" (block, channel),
* PRC-148 "G01 - <channel label>", the PRC-77 (no channels) its frequency, "45.00 MHz".
* The bubble looks like the speaker icon (known / unknown colors, abbreviation or "?").
* The speaker's name is not shown - ACRE does not tell who is on the radio either.
* Independent of the speaker icons; hidden together with the game's HUD (showHUD false).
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

// nobody transmits and no line is left to hide
if (GVAR(radioTransmissions) isEqualTo [] && { GVAR(radioHudState) isEqualTo [] }) exitWith { 0 };

// drop transmissions that ended (after the linger time), whose stop event never came or whose unit is gone
GVAR(radioTransmissions) = GVAR(radioTransmissions) select {
    _x params ["_unit", "", "", "_until"];
    alive _unit && { _until > CBA_missionTime }
};

private _lines = [];

if (SET(radioHud) && { shownHUD param [0, true] } && { (missionNamespace getVariable [ACRE_LANGUAGES, []]) isNotEqualTo [] }) then {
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

            private _picture = getText (configFile >> "CfgWeapons" >> _x >> "picture");
            if (_picture isEqualTo "") then { _picture = RADIO_HUD_ICON };

            // channel as the radio itself shows it: ACRE's own channel description (the text of its transmit hint),
            // shortened - "Block 1 - Channel 16" -> "B1 - CH16", PRC-148 "G01 - <channel label>", PRC-152/117F "03 - <channel name>",
            // PRC-77 "Frequency: 45.00 MHz" -> "45.00 MHz"; ACRE internal, so guarded, "CH3" without it
            private _description = if (isNil "acre_sys_data_fnc_dataEvent") then { "" } else {
                [_x, "getChannelDescription"] call acre_sys_data_fnc_dataEvent
            };
            private _channelText = if (isNil "_description" || { !(_description isEqualType "") } || { _description isEqualTo "" }) then {
                format ["CH%1", [_x] call acre_api_fnc_getRadioChannel]
            } else {
                {
                    _description = [_description, _x select 0, _x select 1] call CBA_fnc_replace;
                } forEach [["Frequency: ", ""], ["Block ", "B"], ["Channel ", "CH"], [" -- Network ID ", " NET "]];
                _description
            };

            // PTT key 1-3, "" if the radio is not on one of them
            private _pttIndex = (_pttRadios select [0, 3]) find _x;
            private _ptt = ["", format ["%1 %2", LLSTRING(radioHud_ptt), _pttIndex + 1]] select (_pttIndex >= 0);

            _lines pushBack [
                _picture,
                _bubbleText,
                _isKnown,
                // ear: "LEFT", "RIGHT" or "CENTER" (stereo)
                toUpper ([_x] call acre_api_fnc_getRadioSpatial),
                _channelText,
                _ptt,
                ["", [_x] call acre_api_fnc_getDisplayName] select SET(radioHudName)
            ];
        } forEach _receivers;

        if (count _lines >= RADIO_HUD_MAX) then { break };
    } forEach GVAR(radioTransmissions);
};

// no mission display yet: try again on the next call, with the state untouched
private _display = findDisplay 46;
if (isNull _display) exitWith { 0 };

// new colors or a new display redraw the lines too
private _look = [_display, SET(colorBase), SET(colorContrast)];
if (_lines isEqualTo GVAR(radioHudState) && { _look isEqualTo GVAR(radioHudLook) }) exitWith { count _lines };
GVAR(radioHudState) = _lines;
GVAR(radioHudLook)  = _look;

// controls per line: [radio picture, bubble picture, bubble text, info text, whole headset, lit half of the headset]
// created on first use (and again for a new display)
private _ctrls = uiNamespace getVariable [QGVAR(radioHudCtrls), []];
if (_ctrls isNotEqualTo [] && { ctrlParent ((_ctrls select 0) select 0) isNotEqualTo _display }) then { _ctrls = [] };
while { count _ctrls < RADIO_HUD_MAX } do {
    private _line = ["RscPicture", "RscPicture", "RscStructuredText", "RscStructuredText", "RscPicture", "RscPicture"] apply {
        _display ctrlCreate [_x, -1]
    };
    { _x ctrlEnable false } forEach _line;
    _ctrls pushBack _line;
};
uiNamespace setVariable [QGVAR(radioHudCtrls), _ctrls];

// layout: sizes as share of the screen height, so the icons stay square on wide screens
private _unitW   = safeZoneH * pixelW / pixelH;
private _h       = GVAR(radioHudHeight) * safeZoneH;
private _iconW   = GVAR(radioHudHeight) * _unitW;
private _gap     = 0.25 * _iconW;
private _lineGap = 0.2 * _h;
private _headsetW = _iconW * GVAR(radioHudHeadsetSize);
private _headsetH = _h * GVAR(radioHudHeadsetSize);
private _textW   = GVAR(radioHudWidth) * _unitW;
// fixed top edge: the list grows downwards, a new line never moves the lines above it
private _top     = safeZoneY + GVAR(radioHudY) * safeZoneH;
// left edges, left to right
private _radioX   = safeZoneX + GVAR(radioHudX) * safeZoneW;
private _bubbleX  = _radioX + _iconW + _gap;
private _headsetX = _bubbleX + _iconW + _gap;
private _infoX    = _headsetX + _headsetW + _gap;

// [bubble, text] colors - index 0: unknown language, 1: known language
private _colors = [
    [SET(colorContrast), SET(colorBase)],
    [SET(colorBase),     SET(colorContrast)]
];

{
    _x params ["_radioCtrl", "_bubbleCtrl", "_bubbleTextCtrl", "_infoCtrl", "_headsetCtrl", "_headsetHalfCtrl"];
    private _show = _forEachIndex < count _lines;
    { _x ctrlShow _show } forEach _x;
    if (!_show) then { continue };

    (_lines select _forEachIndex) params ["_picture", "_bubbleText", "_isKnown", "_ear", "_channel", "_ptt", "_name"];
    (_colors select _isKnown) params ["_bubbleColor", "_textColor"];
    private _posY = _top + _forEachIndex * (_h + _lineGap);

    _radioCtrl ctrlSetPosition [_radioX, _posY, _iconW, _h];
    _radioCtrl ctrlSetText _picture;
    _radioCtrl ctrlCommit 0;

    _bubbleCtrl ctrlSetPosition [_bubbleX, _posY, _iconW, _h];
    _bubbleCtrl ctrlSetText ICON_BUBBLE;
    _bubbleCtrl ctrlSetTextColor _bubbleColor;
    _bubbleCtrl ctrlCommit 0;

    // text centred in the upper part of the bubble, above its tail
    _bubbleTextCtrl ctrlSetPosition [_bubbleX, _posY, _iconW, _h];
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

    // headset: stereo fully lit; one ear: the whole headset dim, the ear's half lit on top, with a soft edge
    private _stereo = !(_ear in ["LEFT", "RIGHT"]);
    _headsetHalfCtrl ctrlShow !_stereo;
    {
        _x params ["_ctrl", "_texture", "_color"];
        _ctrl ctrlSetPosition [_headsetX, _posY + (_h - _headsetH) / 2, _headsetW, _headsetH];
        _ctrl ctrlSetText _texture;
        _ctrl ctrlSetTextColor _color;
        _ctrl ctrlCommit 0;
    } forEach [
        [_headsetCtrl,     ICON_HEADSET, [SET(colorContrast), SET(colorBase)] select _stereo],
        [_headsetHalfCtrl, [ICON_HEADSET_RIGHT, ICON_HEADSET_LEFT] select (_ear == "LEFT"), SET(colorBase)]
    ];

    // info text with Arma's thin outline (shadow 2), vertically centred on the line
    _infoCtrl ctrlSetPosition [_infoX, _posY, _textW, _h];
    _infoCtrl ctrlSetStructuredText parseText format [
        "<t font='%1' size='%2' color='%3' shadow='2'>%4</t>",
        ICON_TEXT_FONT,
        GVAR(radioHudLineSize),
        SET(colorBase) call BIS_fnc_colorRGBAtoHTML,
        ([_channel, _ptt, _name] select { _x isNotEqualTo "" }) joinString "   "
    ];
    _infoCtrl ctrlCommit 0;
    _infoCtrl ctrlSetPositionY (_posY + (_h - ctrlTextHeight _infoCtrl) / 2);
    _infoCtrl ctrlCommit 0;
} forEach _ctrls;

count _lines
