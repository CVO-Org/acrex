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

private _category = [LSTRING(set_cat_main), LSTRING(set_cat_icon)];

[ QSET(enabled),          "CHECKBOX", SETLSTRING(enabled),          _category, true,                     0 ] call CBA_fnc_addSetting;
[ QSET(range),            "SLIDER",   SETLSTRING(range),            _category, [5, 100, 30, 0],          0 ] call CBA_fnc_addSetting;
[ QSET(scaleWithVolume),  "CHECKBOX", SETLSTRING(scaleWithVolume),  _category, true,                     0 ] call CBA_fnc_addSetting;
[ QSET(sizeByVolume),     "CHECKBOX", SETLSTRING(sizeByVolume),     _category, true,                     0 ] call CBA_fnc_addSetting;
[ QSET(fadeMode),         "LIST",     SETLSTRING(fadeMode),         _category, [
    [FADE_MODE_ALPHA, FADE_MODE_SIZE, FADE_MODE_BOTH],
    [LSTRING(fadeMode_alpha), LSTRING(fadeMode_size), LSTRING(fadeMode_both)],
    2
], 0 ] call CBA_fnc_addSetting;
[ QSET(fadeStart),        "SLIDER",   SETLSTRING(fadeStart),        _category, [0, 0.95, 0.5, 0, true],  0 ] call CBA_fnc_addSetting;
[ QSET(sizeWhisper),      "SLIDER",   SETLSTRING(sizeWhisper),      _category, [0.2, 1, 0.6, 2],         0 ] call CBA_fnc_addSetting;
[ QSET(sizeShout),        "SLIDER",   SETLSTRING(sizeShout),        _category, [1, 3, 1.4, 2],           0 ] call CBA_fnc_addSetting;
[ QSET(sizeEdge),         "SLIDER",   SETLSTRING(sizeEdge),         _category, [0.1, 1, 0.4, 0, true],   0 ] call CBA_fnc_addSetting;
[ QSET(alphaMin),         "SLIDER",   SETLSTRING(alphaMin),         _category, [0, 1, 0, 0, true],       0 ] call CBA_fnc_addSetting;
[ QSET(alphaMax),         "SLIDER",   SETLSTRING(alphaMax),         _category, [0.1, 1, 0.8, 0, true],   0 ] call CBA_fnc_addSetting;
[ QSET(lingerTime),       "SLIDER",   SETLSTRING(lingerTime),       _category, [0, 10, 1.5, 1],          0 ] call CBA_fnc_addSetting;
[ QSET(iconSize),         "SLIDER",   SETLSTRING(iconSize),         _category, [0.5, 3, 1.25, 2],        0 ] call CBA_fnc_addSetting;
[ QSET(colorKnown),       "COLOR",    SETLSTRING(colorKnown),       _category, COLOR_SAND_LIGHT,         0 ] call CBA_fnc_addSetting;
[ QSET(colorKnownText),   "COLOR",    SETLSTRING(colorKnownText),   _category, COLOR_TEXT_DARK,          0 ] call CBA_fnc_addSetting;
[ QSET(colorUnknown),     "COLOR",    SETLSTRING(colorUnknown),     _category, COLOR_SAND_DARK,          0 ] call CBA_fnc_addSetting;
[ QSET(colorUnknownText), "COLOR",    SETLSTRING(colorUnknownText), _category, COLOR_TEXT_LIGHT,         0 ] call CBA_fnc_addSetting;
[ QSET(showUnknownName),  "CHECKBOX", SETLSTRING(showUnknownName),  _category, false,                    0 ] call CBA_fnc_addSetting;
