#include "script_component.hpp"

class CfgPatches {
    class ADDON {

        // Meta information for editor
        name = ADDON_NAME;
        author = ECSTRING(main,author);
        authors[] = {"Zorn"};

        url = ECSTRING(main,url);

        VERSION_CONFIG;

        // Addon Specific Information
        // Minimum compatible version. When the game's version is lower, pop-up warning will appear when launching the game.
        requiredVersion = REQUIRED_VERSION;

        // Required addons, used for setting load order.
        // When any of the addons is missing, pop-up warning will appear when launching the game.
        requiredAddons[] = {QPVAR(relay), QPVAR(housings), "cba_main", "ace_interact_menu", "ace_common", "acre_main", "acre_api", "acre_sys_core", "acre_sys_data", "acre_sys_rack", "acre_sys_gsa", "acre_sys_components"};

        // Optional. If this is 1, if any of requiredAddons[] entry is missing in your game the entire config will be ignored and return no error (but in rpt) so useful to make a compat Mod (Since Arma 3 2.14)
        skipWhenMissingDependencies = 1;

        // List of objects (CfgVehicles classes) contained in the addon. Important also for Zeus content (units and groups)
        units[] = {QGVAR(deployed_sand), QGVAR(deployed_olive), QGVAR(deployed_black), QGVAR(deployed_gray), QGVAR(deployed_prc117f_olive), QGVAR(deployed_prc152_olive), QGVAR(deployed_prc148_olive)};

        // List of weapons (CfgWeapons classes) contained in the addon.
        weapons[] = {QGVAR(case_sand), QGVAR(case_olive), QGVAR(case_black), QGVAR(case_gray), QGVAR(case_prc117f_olive), QGVAR(case_prc152_olive), QGVAR(case_prc148_olive)};

    };
};

#include "CfgFunctions.hpp"
#include "CfgVehicles.hpp"
#include "CfgWeapons.hpp"
#include "XEH\CfgXEH.hpp"
