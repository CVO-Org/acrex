class CfgVehicles {
    class Logic;
    class Module_F: Logic {
        class AttributesBase {
            class Edit;
            class Combo;
            class Checkbox;
            class ModuleDescription;
        };
        class ModuleDescription;
    };

    // Coverage map: signal quality per map square, direct and over the relays. Controls in the map's diary.
    class GVAR(moduleCoverage): Module_F {
        scope = 2;
        displayName = CSTRING(coverage);
        icon = "\a3\Modules_F_Curator\Data\iconRadio_ca.paa";
        category = QGVAR(modules);
        function = QFUNC(moduleCoverage);
        functionPriority = 10;
        isGlobal = 1;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class CellSize: Edit {
                displayName = CSTRING(attr_cellSize);
                tooltip = CSTRING(attr_cellSize_desc);
                property = QGVAR(coverage_cellSize);
                typeName = "NUMBER";
                defaultValue = "100";
            };
            class Radius: Edit {
                displayName = CSTRING(attr_radius);
                tooltip = CSTRING(attr_radius_desc);
                property = QGVAR(coverage_radius);
                typeName = "NUMBER";
                defaultValue = "3000";
            };
            class Radio: Combo {
                displayName = CSTRING(attr_radio);
                tooltip = CSTRING(attr_radio_desc);
                property = QGVAR(coverage_radio);
                typeName = "NUMBER";
                defaultValue = "2";
                class values {
                    class PRC343 { name = "AN/PRC-343"; value = 0; };
                    class PRC148 { name = "AN/PRC-148"; value = 1; };
                    class PRC152 { name = "AN/PRC-152"; value = 2; };
                    class PRC117F { name = "AN/PRC-117F"; value = 3; };
                };
            };
            class MeasureAtStart: Checkbox {
                displayName = CSTRING(attr_measureAtStart);
                tooltip = CSTRING(attr_measureAtStart_desc);
                property = QGVAR(coverage_measureAtStart);
                defaultValue = "true";
            };
            class AutoRelays: Checkbox {
                displayName = CSTRING(attr_autoRelays);
                tooltip = CSTRING(attr_autoRelays_desc);
                property = QGVAR(coverage_autoRelays);
                defaultValue = "false";
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = CSTRING(coverage_desc);
        };
    };

    // Radio HUD: reception between the players while someone transmits - for multiplayer tests
    class GVAR(moduleHud): Module_F {
        scope = 2;
        displayName = CSTRING(hud);
        icon = "\a3\Modules_F_Curator\Data\iconRadio_ca.paa";
        category = QGVAR(modules);
        function = QFUNC(moduleHud);
        functionPriority = 10;
        isGlobal = 1;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class Share: Checkbox {
                displayName = CSTRING(attr_share);
                tooltip = CSTRING(attr_share_desc);
                property = QGVAR(hud_share);
                defaultValue = "true";
            };
            class Hold: Edit {
                displayName = CSTRING(attr_hold);
                tooltip = CSTRING(attr_hold_desc);
                property = QGVAR(hud_hold);
                typeName = "NUMBER";
                defaultValue = "5";
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = CSTRING(hud_desc);
        };
    };
};
