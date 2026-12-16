private _category = [LSTRING(set_cat_main)];

// one per radio in acrex_racks_radios, also those of other mods: may players mount it? The server's value counts
{
    private _name = getText (configFile >> "CfgWeapons" >> configName _x >> "displayName");
    [ format [QSET(allow_%1), configName _x], "CHECKBOX", [_name, LSTRING(set_allow_desc)], _category, true, 1 ] call CBA_fnc_addSetting;
} forEach ("true" configClasses (configFile >> QGVAR(radios)));
