// CBA sorts sub-categories by name, so the names carry a number;
// the settings inside keep the order they are added in
private _categoryIcon   = [LSTRING(set_cat_main), LSTRING(set_cat_icon)];
private _categoryRadio  = [LSTRING(set_cat_main), LSTRING(set_cat_radio)];
private _categoryShared = [LSTRING(set_cat_main), LSTRING(set_cat_shared)];
private _categoryZeus   = [LSTRING(set_cat_main), LSTRING(set_cat_zeus)];

// Speaker Icons
[ QSET(enabled),         "CHECKBOX", SETLSTRING(enabled),         _categoryIcon,   true,                    0 ] call CBA_fnc_addSetting;
[ QSET(range),           "SLIDER",   SETLSTRING(range),           _categoryIcon,   [5, 100, 30, 0],         0 ] call CBA_fnc_addSetting;
[ QSET(lineOfSight),     "CHECKBOX", SETLSTRING(lineOfSight),     _categoryIcon,   true,                    0 ] call CBA_fnc_addSetting;
[ QSET(iconSize),        "SLIDER",   SETLSTRING(iconSize),        _categoryIcon,   [0.5, 3, 1.25, 2],       0 ] call CBA_fnc_addSetting;
[ QSET(alphaMax),        "SLIDER",   SETLSTRING(alphaMax),        _categoryIcon,   [0.1, 1, 0.8, 0, true],  0 ] call CBA_fnc_addSetting;

// Radio Line
[ QSET(radioHud),        "CHECKBOX", SETLSTRING(radioHud),        _categoryRadio,  true,                    0 ] call CBA_fnc_addSetting;
[ QSET(radioHudName),    "CHECKBOX", SETLSTRING(radioHudName),    _categoryRadio,  false,                   0 ] call CBA_fnc_addSetting;

// Shared by all
[ QSET(showUnknownName), "CHECKBOX", SETLSTRING(showUnknownName), _categoryShared, false,                   0 ] call CBA_fnc_addSetting;
[ QSET(colorBase),       "COLOR",    SETLSTRING(colorBase),       _categoryShared, COLOR_SAND_LIGHT,        0 ] call CBA_fnc_addSetting;
[ QSET(colorContrast),   "COLOR",    SETLSTRING(colorContrast),   _categoryShared, COLOR_SAND_DARK,         0 ] call CBA_fnc_addSetting;

// Zeus View
[ QSET(zeusView),        "CHECKBOX", SETLSTRING(zeusView),        _categoryZeus,   true,                    0 ] call CBA_fnc_addSetting;
