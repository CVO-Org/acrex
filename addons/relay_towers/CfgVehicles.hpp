class CfgVehicles {
    class Land_DataTerminal_01_F;
    // where Radio Station Racks are connected to a tower's antenna, placed by the server (acrex_relay_towers_fnc_addBox). A model of the
    // game for now
    class GVAR(box): Land_DataTerminal_01_F {
        scope = 1;
        scopeCurator = 0;
        displayName = CSTRING(box);
        // ACRE2 asks this for the place of the antenna (sys_components fnc_findAntenna), and so does acrex_racks_fnc_getRelayRadios
        acre_antennaPosFnc = QFUNC(getAntennaBase);
    };
};
