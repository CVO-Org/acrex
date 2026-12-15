/*
here, you put in your CBA Settings so they are available in the editor!

https://github.com/CBATeam/CBA_A3/wiki/CBA-Settings-System#create-a-custom-setting-for-mission-or-mod

MACROS Used:
SETLSTRING(test) -> [LSTRING(set_test), LSTRING(set_test_desc)] -> STR_prefix_component_set_test // STR_prefix_component_set_test_desc


SET(test) -> ADDON_set_test
QSET(test) -> "ADDON_set_test"
*/

/*
[
    QSET(enable),                            //    _setting     - Unique setting name. Matches resulting variable name <STRING>
    "CHECKBOX",                                //    _settingType - Type of setting. Can be "CHECKBOX", "EDITBOX", "LIST", "SLIDER", "COLOR" or "TIME" <STRING>
    SETLSTRING(enable),
                                            //    _title       - Display name or display name + tooltip (optional, default: same as setting name) <STRING, ARRAY>
    [LSTRING(set_cat_main)],                //    _category    - Category for the settings menu + optional sub-category <STRING, ARRAY>
    true,                                    //    _valueInfo   - Extra properties of the setting depending of _settingType. See examples below <ANY>
    1,                                        //    _isGlobal    - 1: all clients share the same setting, 2: setting can't be overwritten (optional, default: 0) <NUMBER>
    {},                                        //    _script      - Script to execute when setting is changed. (optional) <CODE>
    false                                    //    _needRestart - Setting will be marked as needing mission restart after being changed. (optional, default false) <BOOL>
] call CBA_fnc_addSetting;
*/

// sub-categories: CBA sorts them by name, so the names carry a number (1. Speaker Icon ... 6. Colors);
// the settings inside keep the order they are added in
private _category          = [LSTRING(set_cat_main), LSTRING(set_cat_icon)];
private _categoryIconStyle = [LSTRING(set_cat_main), LSTRING(set_cat_iconStyle)];
private _categoryColors    = [LSTRING(set_cat_main), LSTRING(set_cat_colors)];
private _categoryReminder  = [LSTRING(set_cat_main), LSTRING(set_cat_reminder)];
private _categoryRadio     = [LSTRING(set_cat_main), LSTRING(set_cat_radio)];
private _categoryRadioStyle = [LSTRING(set_cat_main), LSTRING(set_cat_radioStyle)];

// Speaker Icon: what is shown, how far
[ QSET(enabled),          "CHECKBOX", SETLSTRING(enabled),          _category, true,                     0 ] call CBA_fnc_addSetting;
[ QSET(range),            "SLIDER",   SETLSTRING(range),            _category, [5, 100, 30, 0],          0 ] call CBA_fnc_addSetting;
[ QSET(scaleWithVolume),  "CHECKBOX", SETLSTRING(scaleWithVolume),  _category, true,                     0 ] call CBA_fnc_addSetting;
[ QSET(iconSize),         "SLIDER",   SETLSTRING(iconSize),         _category, [0.5, 3, 1.25, 2],        0 ] call CBA_fnc_addSetting;
[ QSET(lingerTime),       "SLIDER",   SETLSTRING(lingerTime),       _category, [0, 10, 1.5, 1],          0 ] call CBA_fnc_addSetting;
[ QSET(showUnknownName),  "CHECKBOX", SETLSTRING(showUnknownName),  _category, false,                    0 ] call CBA_fnc_addSetting;

// Speaker Icon Style: size by voice volume, fading with distance
[ QSET(sizeByVolume),     "CHECKBOX", SETLSTRING(sizeByVolume),     _categoryIconStyle, true,                    0 ] call CBA_fnc_addSetting;
[ QSET(sizeWhisper),      "SLIDER",   SETLSTRING(sizeWhisper),      _categoryIconStyle, [0.2, 1, 0.6, 2],        0 ] call CBA_fnc_addSetting;
[ QSET(sizeShout),        "SLIDER",   SETLSTRING(sizeShout),        _categoryIconStyle, [1, 3, 1.4, 2],          0 ] call CBA_fnc_addSetting;
[ QSET(fadeMode),         "LIST",     SETLSTRING(fadeMode),         _categoryIconStyle, [
    [FADE_MODE_ALPHA, FADE_MODE_SIZE, FADE_MODE_BOTH],
    [LSTRING(fadeMode_alpha), LSTRING(fadeMode_size), LSTRING(fadeMode_both)],
    2
], 0 ] call CBA_fnc_addSetting;
[ QSET(fadeStart),        "SLIDER",   SETLSTRING(fadeStart),        _categoryIconStyle, [0, 0.95, 0.5, 0, true], 0 ] call CBA_fnc_addSetting;
[ QSET(sizeEdge),         "SLIDER",   SETLSTRING(sizeEdge),         _categoryIconStyle, [0.1, 1, 0.4, 0, true],  0 ] call CBA_fnc_addSetting;
[ QSET(alphaMin),         "SLIDER",   SETLSTRING(alphaMin),         _categoryIconStyle, [0, 1, 0, 0, true],      0 ] call CBA_fnc_addSetting;
[ QSET(alphaMax),         "SLIDER",   SETLSTRING(alphaMax),         _categoryIconStyle, [0.1, 1, 0.8, 0, true],  0 ] call CBA_fnc_addSetting;

// Colors: two for the whole feature - base and contrast
[ QSET(colorBase),     "COLOR", SETLSTRING(colorBase),     _categoryColors, COLOR_SAND_LIGHT, 0 ] call CBA_fnc_addSetting;
[ QSET(colorContrast), "COLOR", SETLSTRING(colorContrast), _categoryColors, COLOR_SAND_DARK,  0 ] call CBA_fnc_addSetting;

// Own language
[ QSET(reminder),         "CHECKBOX", SETLSTRING(reminder),         _categoryReminder, true, 0 ] call CBA_fnc_addSetting;

// Radio: the line per receiving radio and which elements it shows
[ QSET(radioHud),         "CHECKBOX", SETLSTRING(radioHud),         _categoryRadio, true,  0 ] call CBA_fnc_addSetting;
[ QSET(radioHudIcon),     "CHECKBOX", SETLSTRING(radioHudIcon),     _categoryRadio, true,  0 ] call CBA_fnc_addSetting;
[ QSET(radioHudLanguage), "CHECKBOX", SETLSTRING(radioHudLanguage), _categoryRadio, true,  0 ] call CBA_fnc_addSetting;
[ QSET(radioHudEar),      "CHECKBOX", SETLSTRING(radioHudEar),      _categoryRadio, true,  0 ] call CBA_fnc_addSetting;
[ QSET(radioHudChannel),  "CHECKBOX", SETLSTRING(radioHudChannel),  _categoryRadio, true,  0 ] call CBA_fnc_addSetting;
[ QSET(radioHudPtt),      "CHECKBOX", SETLSTRING(radioHudPtt),      _categoryRadio, true,  0 ] call CBA_fnc_addSetting;
[ QSET(radioHudName),     "CHECKBOX", SETLSTRING(radioHudName),     _categoryRadio, false, 0 ] call CBA_fnc_addSetting;

// Radio Style
[ QSET(radioHudTextStyle), "LIST", SETLSTRING(radioHudTextStyle), _categoryRadioStyle, [[0, 1, 2, 3], [LSTRING(textStyle_plain), LSTRING(textStyle_shadow), LSTRING(textStyle_outline), LSTRING(textStyle_outlineThick)], 2], 0 ] call CBA_fnc_addSetting;
[ QSET(radioHudBackdrop),       "CHECKBOX", SETLSTRING(radioHudBackdrop),       _categoryRadioStyle, false, 0 ] call CBA_fnc_addSetting;
[ QSET(radioHudHeadsetOutline), "CHECKBOX", SETLSTRING(radioHudHeadsetOutline), _categoryRadioStyle, false, 0 ] call CBA_fnc_addSetting;
