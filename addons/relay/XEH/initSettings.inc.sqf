private _category = [LSTRING(set_cat_main)];

[ QSET(enabled), "CHECKBOX", SETLSTRING(enabled), _category, true, 1 ] call CBA_fnc_addSetting;

// 1: no chains, and no map of the relays (CHAINS_ON)
[ QSET(maxRelays), "SLIDER", SETLSTRING(maxRelays), _category, [1, 8, 3, 0], 1 ] call CBA_fnc_addSetting;

// percent of the quality that is left (acrex_relay_fnc_applyLoss)
[ QSET(loss), "SLIDER", SETLSTRING(loss), _category, [0, 50, 15, 0], 1 ] call CBA_fnc_addSetting;
