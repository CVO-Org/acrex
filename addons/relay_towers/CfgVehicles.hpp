#define RADIO_COMBO(SLOT,DEFAULT) \
    class DOUBLES(Radio,SLOT): Combo { \
        displayName = CSTRING(DOUBLES(attr_radio,SLOT)); \
        tooltip = CSTRING(attr_radio_desc); \
        property = QGVAR(DOUBLES(radio,SLOT)); \
        typeName = "STRING"; \
        defaultValue = DEFAULT; \
        class values { \
            class none    { name = ECSTRING(housings,radio_none); value = ""; }; \
            class prc117f { name = "AN/PRC-117F"; value = "prc117f"; }; \
            class prc152  { name = "AN/PRC-152";  value = "prc152"; }; \
            class prc148  { name = "AN/PRC-148";  value = "prc148"; }; \
        }; \
    }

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

    // Relay tower: puts a cabinet with radios on the nearest known tower and makes it a relay
    class GVAR(module): Module_F {
        scope = 2;
        scopeCurator = 2;
        displayName = CSTRING(module);
        icon = "\a3\Modules_F_Curator\Data\iconRadio_ca.paa";
        category = QGVAR(modules);
        function = QFUNC(moduleTower);
        functionPriority = 10;
        isGlobal = 1;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class Radius: Edit {
                displayName = CSTRING(attr_radius);
                tooltip = CSTRING(attr_radius_desc);
                property = QGVAR(radius);
                typeName = "NUMBER";
                defaultValue = "50";
            };
            class Active: Checkbox {
                displayName = ECSTRING(relay,attr_active);
                tooltip = ECSTRING(relay,attr_active_desc);
                property = QGVAR(active);
                typeName = "BOOL";
                defaultValue = "true";
            };
            class Preset: Combo {
                displayName = ECSTRING(relay,attr_preset);
                tooltip = ECSTRING(relay,attr_preset_desc);
                property = QGVAR(preset);
                typeName = "STRING";
                defaultValue = "''";
                class values {
                    class none     { name = ECSTRING(relay,attr_preset_none); value = ""; };
                    class default1 { name = "default";  value = "default"; };
                    class default2 { name = "default2"; value = "default2"; };
                    class default3 { name = "default3"; value = "default3"; };
                    class default4 { name = "default4"; value = "default4"; };
                };
            };
            RADIO_COMBO(1,"'prc117f'");
            RADIO_COMBO(2,"'prc117f'");
            RADIO_COMBO(3,"''");
            RADIO_COMBO(4,"''");
            RADIO_COMBO(5,"''");
            class Colour: Combo {
                displayName = ECSTRING(housings,colour);
                tooltip = ECSTRING(housings,colour_desc);
                property = QGVAR(colour);
                typeName = "STRING";
                defaultValue = "'gray'";
                class values {
                    class gray  { name = ECSTRING(housings,colour_gray);  value = "gray"; };
                    class olive { name = ECSTRING(housings,colour_olive); value = "olive"; };
                    class black { name = ECSTRING(housings,colour_black); value = "black"; };
                    class sand  { name = ECSTRING(housings,colour_sand);  value = "sand"; };
                };
            };
            class Wear: Combo {
                displayName = ECSTRING(housings,wear);
                tooltip = ECSTRING(housings,wear_desc);
                property = QGVAR(wear);
                typeName = "STRING";
                defaultValue = "'light'";
                class values {
                    class new       { name = ECSTRING(housings,wear_new);       value = "new"; };
                    class light     { name = ECSTRING(housings,wear_light);     value = "light"; };
                    class weathered { name = ECSTRING(housings,wear_weathered); value = "weathered"; };
                };
            };
            class Racks: Combo {
                displayName = ECSTRING(housings,racks);
                tooltip = CSTRING(attr_racks_desc);
                property = QGVAR(racks);
                typeName = "NUMBER";
                defaultValue = "0";
                class values {
                    class listed { name = CSTRING(attr_listed); value = 0; };
                    class racks1 { name = "1"; value = 1; };
                    class racks2 { name = "2"; value = 2; };
                    class racks3 { name = "3"; value = 3; };
                    class racks4 { name = "4"; value = 4; };
                    class racks5 { name = "5"; value = 5; };
                };
            };
            class Mounting: Combo {
                displayName = ECSTRING(housings,mounting);
                tooltip = ECSTRING(housings,mounting_desc);
                property = QGVAR(mounting);
                typeName = "STRING";
                defaultValue = "''";
                class values {
                    class listed     { name = CSTRING(attr_listed); value = ""; };
                    class ground     { name = ECSTRING(housings,mounting_ground); value = "ground"; };
                    class post       { name = ECSTRING(housings,mounting_post);   value = "post"; };
                    class mast       { name = ECSTRING(housings,mounting_mast);   value = "mast"; };
                    class noMounting { name = ECSTRING(housings,mounting_none);   value = "none"; };
                };
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = CSTRING(module_desc);
        };
    };

    // the cabinet the module places: it is the relay and carries the racks, so it needs the ACE actions
    class EGVAR(housings,cabinet);
    class GVAR(cabinet): EGVAR(housings,cabinet) {
        scope = 1;
        scopeCurator = 0;

        XEH_ENABLED;

        // at the door, at a height every size has; on its own post the cabinet hangs higher
        class ACE_Actions {
            class ACE_MainActions {
                displayName = ECSTRING(relay,relay);
                selection = "";
                distance = 4;
                condition = "true";
                position = QUOTE([ARR_3(0,0.2,0.5 + 0.85 * parseNumber (_target getVariable [ARR_2(QQEGVAR(housings,mounting),'')] == 'post'))]);
                class GVAR(check) {
                    displayName = ECSTRING(relay,check);
                    condition = "alive _target";
                    statement = QUOTE([_target] call EFUNC(relay,checkRelay));
                };
            };
        };
    };
};
