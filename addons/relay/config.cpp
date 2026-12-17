#include "script_component.hpp"

class CfgPatches {
    class ADDON {
        name = ADDON_NAME;
        author = ECSTRING(main,author);
        authors[] = {"Zorn"};

        url = ECSTRING(main,url);

        VERSION_CONFIG;

        requiredVersion = REQUIRED_VERSION;

        requiredAddons[] = {QPVAR(main), QPVAR(racks), "cba_main", "acre_main", "acre_api", "acre_sys_core", "acre_sys_data", "acre_sys_rack", "acre_sys_radio", "acre_sys_signal", "acre_sys_components"};

        skipWhenMissingDependencies = 1;

        units[] = {QGVAR(medium), QGVAR(large)};

        weapons[] = {};

    };
};

#include "CfgFunctions.hpp"
#include "CfgRelayRadios.hpp"
#include "CfgVehicles.hpp"
#include "XEH\CfgXEH.hpp"
