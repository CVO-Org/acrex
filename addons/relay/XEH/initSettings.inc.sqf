private _category = [LSTRING(set_cat_main)];

[ QSET(enabled), "CHECKBOX", SETLSTRING(enabled), _category, true, 1 ] call CBA_fnc_addSetting;
