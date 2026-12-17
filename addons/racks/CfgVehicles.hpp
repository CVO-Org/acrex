class CfgVehicles {
    class Logic;
    class Module_F: Logic {
        class ModuleDescription;
    };
    // Zeus only: dropped on a Radio Station Rack, it opens a window with its values. Works without Zeus Enhanced
    class GVAR(moduleEdit): Module_F {
        scope = 1;
        scopeCurator = 2;
        displayName = CSTRING(edit);
        icon = "\a3\Modules_F_Curator\Data\iconRadio_ca.paa";
        category = QGVAR(modules);
        function = QFUNC(moduleEdit);
        functionPriority = 1;
        isGlobal = 1;
        isTriggerActivated = 0;
        isDisposable = 0;
        curatorCanAttach = 1;
        class ModuleDescription: ModuleDescription {
            description = CSTRING(edit_desc);
        };
    };

    // ACRE2's action to connect a player's own radio isn't offered for a ground spike that a rack is connected to: without a radio in the
    // rack ACRE2 would take it for free. The rest of the conditions as in ACRE2 (sys_gsa CfgVehicles.hpp, 2.14)
    class House;
    class vhf30108Item: House {
        class ACE_Actions {
            class ACE_MainActions {
                class ACRE_connect {
                    condition = QUOTE(!([ARR_2(_player,_target)] call acre_sys_gsa_fnc_isAntennaConnected) && {!([_target] call FUNC(hasRacks))} && {[ARR_2(_player,_target)] call acre_sys_gsa_fnc_hasCompatibleRadios});
                };
            };
        };
    };
    class vhf30108spike: House {
        class ACE_Actions {
            class ACE_MainActions {
                class ACRE_connect {
                    condition = QUOTE(!([ARR_2(_player,_target)] call acre_sys_gsa_fnc_isAntennaConnected) && {!([_target] call FUNC(hasRacks))});
                };
            };
        };
    };
};

// the place of all Radio Station Racks in 3DEN and Zeus, under ACRE Extended
class CfgEditorSubcategories {
    class GVAR(subcategory) {
        displayName = CSTRING(subcategory);
    };
};
