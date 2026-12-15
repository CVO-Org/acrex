#include "script_component.hpp"

// Only for DEV builds: a stable build (_DEV_VERSION_ 0, set by .hemtt\scripts\set_RELEASE_VERSION_STABLE.rhai) requires an
// addon that doesn't exist, so with skipWhenMissingDependencies the game leaves out this whole config
#if _DEV_VERSION_ == 1
#define DEV_ONLY "cba_main"
#else
#define DEV_ONLY "acrex_debug_only_in_dev_builds"
#endif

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
        requiredAddons[] = {QPVAR(main), QPVAR(relay), DEV_ONLY, "A3_Modules_F", "acre_main", "acre_sys_core", "acre_sys_signal"};

        // Optional. If this is 1, if any of requiredAddons[] entry is missing in your game the entire config will be ignored and return no error (but in rpt) so useful to make a compat Mod (Since Arma 3 2.14)
        skipWhenMissingDependencies = 1;

        // List of objects (CfgVehicles classes) contained in the addon. Important also for Zeus content (units and groups)
        units[] = {QGVAR(moduleCoverage), QGVAR(moduleHud)};

        // List of weapons (CfgWeapons classes) contained in the addon.
        weapons[] = {};

    };
};

#include "CfgFunctions.hpp"
#include "CfgFactionClasses.hpp"
#include "CfgVehicles.hpp"
#include "CfgMarkerColors.hpp"
