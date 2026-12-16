#include "script_component.hpp"

class CfgPatches {
    class ADDON {
        name = ADDON_NAME;
        author = ECSTRING(main,author);
        authors[] = {"Zorn"};

        url = ECSTRING(main,url);

        VERSION_CONFIG;

        requiredVersion = REQUIRED_VERSION;

        requiredAddons[] = {QPVAR(main), "cba_main", "acre_main", "acre_api", "acre_sys_core", "acre_sys_data", "acre_sys_rack", "acre_sys_gsa", "acre_sys_radio", "acre_sys_components"};

        skipWhenMissingDependencies = 1;

        units[] = {};

        weapons[] = {};

    };
};

#include "CfgAcreComponents.hpp"
#include "CfgFunctions.hpp"
#include "CfgRackRadios.hpp"
#include "XEH\CfgXEH.hpp"
