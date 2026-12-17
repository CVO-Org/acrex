#include "script_component.hpp"

class CfgPatches {
    class ADDON {
        name = ADDON_NAME;
        author = ECSTRING(main,author);
        authors[] = {"Zorn"};

        url = ECSTRING(main,url);

        VERSION_CONFIG;

        requiredVersion = REQUIRED_VERSION;

        requiredAddons[] = {QPVAR(racks), QPVAR(relay), QPVAR(housings), "cba_main", "A3_Structures_F"};

        skipWhenMissingDependencies = 1;

        units[] = {};

        weapons[] = {};

    };
};

#include "CfgAntennas.hpp"
#include "CfgFunctions.hpp"
#include "CfgTowers.hpp"
#include "CfgVehicles.hpp"
#include "XEH\CfgXEH.hpp"
