#include "script_component.hpp"

class CfgPatches {
    class ADDON {
        name = ADDON_NAME;
        author = ECSTRING(main,author);
        authors[] = {"Zorn"};

        url = ECSTRING(main,url);

        VERSION_CONFIG;

        requiredVersion = REQUIRED_VERSION;

        requiredAddons[] = {QPVAR(racks), QPVAR(relay), QPVAR(housings), "cba_main", "ace_interact_menu", "ace_common"};

        skipWhenMissingDependencies = 1;

        units[] = {QGVAR(desk_station), QGVAR(cabinet)};

        weapons[] = {};

    };
};

#include "CfgVehicles.hpp"
#include "XEH\CfgXEH.hpp"
