#include "script_component.hpp"

class CfgPatches {
    class ADDON {
        name = ADDON_NAME;
        author = ECSTRING(main,author);
        authors[] = {"Zorn"};

        url = ECSTRING(main,url);

        VERSION_CONFIG;

        requiredVersion = REQUIRED_VERSION;

        requiredAddons[] = {QPVAR(main), QPVAR(relay), QPVAR(housings), "cba_main", "A3_Modules_F"};

        skipWhenMissingDependencies = 1;

        units[] = {QGVAR(module)};

        weapons[] = {};

    };
};

#include "CfgFunctions.hpp"
#include "CfgFactionClasses.hpp"
#include "CfgTowers.hpp"
#include "CfgVehicles.hpp"
#include "XEH\CfgXEH.hpp"
