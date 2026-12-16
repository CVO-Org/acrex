#include "script_component.hpp"

class CfgPatches {
    class ADDON {
        name = ADDON_NAME;
        author = ECSTRING(main,author);
        authors[] = {"Zorn"};

        url = ECSTRING(main,url);

        VERSION_CONFIG;

        requiredVersion = REQUIRED_VERSION;

        requiredAddons[] = {QPVAR(main), "A3_Ui_F", "A3_Modules_F", "cba_main", "ace_interact_menu", "acre_main", "acre_api", "acre_sys_core", "acre_sys_data", "acre_sys_rack", "acre_sys_gsa", "acre_sys_radio", "acre_sys_components"};

        skipWhenMissingDependencies = 1;

        units[] = {QGVAR(moduleEdit)};

        weapons[] = {};

    };
};

#include "CfgAcreComponents.hpp"
#include "CfgAntennas.hpp"
#include "CfgFactionClasses.hpp"
#include "CfgFunctions.hpp"
#include "CfgRackRadios.hpp"
#include "CfgRename.hpp"
#include "CfgEdit.hpp"
#include "CfgVehicles.hpp"
#include "XEH\CfgXEH.hpp"
