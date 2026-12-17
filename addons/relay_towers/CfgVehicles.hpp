class CfgVehicles {
    class EGVAR(housings,connector_box);
    // where Radio Station Racks are connected to a tower's antenna, placed by the server (acrex_relay_towers_fnc_addBox)
    class GVAR(box): EGVAR(housings,connector_box) {
        scope = 1;
        scopeCurator = 0;
        // ACRE2 asks this for the place of the antenna (sys_components fnc_findAntenna), and so does acrex_racks_fnc_getRelayRadios
        acre_antennaPosFnc = QFUNC(getAntennaBase);
    };
};
