private _category = [LSTRING(set_cat_main)];

[ QSET(enabled), "CHECKBOX", SETLSTRING(enabled), _category, true, 1 ] call CBA_fnc_addSetting;

// 1: no chains, and no map of the relays (CHAINS_ON)
[ QSET(maxRelays), "SLIDER", SETLSTRING(maxRelays), _category, [1, 8, 3, 0], 1 ] call CBA_fnc_addSetting;

// who can use the checks at a Radio Station Rack (acrex_relay_fnc_canCheck): CHECK_*
private _who = [[CHECK_EVERYONE, CHECK_HACKERS, CHECK_NOBODY], [LSTRING(set_who_everyone), LSTRING(set_who_hackers), LSTRING(set_who_nobody)], 0];
[ QSET(checkHardware), "LIST", SETLSTRING(checkHardware), _category, _who, 1 ] call CBA_fnc_addSetting;
[ QSET(checkNetwork), "LIST", SETLSTRING(checkNetwork), _category, _who, 1 ] call CBA_fnc_addSetting;

// percent of the quality that is left (acrex_relay_fnc_applyLoss)
[ QSET(loss), "SLIDER", SETLSTRING(loss), _category, [0, 50, 15, 0], 1 ] call CBA_fnc_addSetting;
