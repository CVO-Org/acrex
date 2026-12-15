#include "script_component.hpp"

class CfgPatches {
    class ADDON {
        name = ADDON_NAME;
        author = ECSTRING(main,author);
        authors[] = {"Zorn"};

        url = ECSTRING(main,url);

        VERSION_CONFIG;

        requiredVersion = REQUIRED_VERSION;

        requiredAddons[] = {QPVAR(main), QPVAR(relay), "cba_main", "A3_Data_F"};

        skipWhenMissingDependencies = 1;

        units[] = {QGVAR(desk_station), QGVAR(relay_case), QGVAR(mast_cabinet), QGVAR(tower_cabinet)};

        weapons[] = {};

    };
};

#include "CfgFunctions.hpp"
#include "CfgRadios.hpp"
#include "CfgVehicles.hpp"
