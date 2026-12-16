class CBA_Extended_EventHandlers;

class CfgVehicles {

    // deploy a carried relay case: ACE self interaction > Equipment
    class Man;
    class CAManBase: Man {
        class ACE_SelfActions {
            class ACE_Equipment {
                class GVAR(deploy) {
                    displayName = CSTRING(deploy);
                    condition = QUOTE([_player] call FUNC(canDeploy));
                    statement = "";
                    insertChildren = QUOTE([_player] call FUNC(deploy));
                    showDisabled = 0;
                    icon = "\a3\ui_f\data\igui\cfg\actions\take_ca.paa";
                };
            };
        };
    };

    // the deployed case: a vanilla plastic case (#5 for own models), one class per colour
    class Land_PlasticCase_01_medium_F;
    class Land_PlasticCase_01_medium_olive_F;
    class Land_PlasticCase_01_medium_black_F;

    #define RELAY_CASE(colour,parent) \
    class GVAR(DOUBLES(deployed,colour)): parent { \
        scope = 2; \
        scopeCurator = 2; \
        displayName = CSTRING(DOUBLES(deployed,colour)); \
        editorCategory = QEGVAR(relay,category); \
        editorSubcategory = QGVAR(subcategory); \
        GVAR(item) = QGVAR(DOUBLES(case,colour)); \
        GVAR(isCase) = 1; \
        class EventHandlers { \
            class CBA_Extended_EventHandlers: CBA_Extended_EventHandlers {}; \
        }; \
        maximumLoad = 0; \
        transportMaxWeapons = 0; \
        transportMaxMagazines = 0; \
        transportMaxBackpacks = 0; \
        class TransportItems {}; \
        class TransportMagazines {}; \
        class TransportWeapons {}; \
        class TransportBackpacks {}; \
        class Attributes { \
            class GVAR(radio) { \
                displayName = CSTRING(attr_radio); \
                tooltip = CSTRING(attr_radio_desc); \
                property = QGVAR(radio); \
                control = "Combo"; \
                typeName = "STRING"; \
                defaultValue = "''"; \
                expression = QUOTE(_this setVariable [ARR_2(QQGVAR(radio),_value)]); \
                class Values { \
                    class none   { name = CSTRING(attr_radio_none); value = ""; }; \
                    class prc117 { name = "AN/PRC-117F"; value = "ACRE_PRC117F"; }; \
                    class prc152 { name = "AN/PRC-152"; value = "ACRE_PRC152"; }; \
                    class prc148 { name = "AN/PRC-148"; value = "ACRE_PRC148"; }; \
                }; \
            }; \
            class GVAR(channel) { \
                displayName = CSTRING(attr_channel); \
                tooltip = ECSTRING(relay,attr_channel_desc); \
                property = QGVAR(channel); \
                control = "EditShort"; \
                typeName = "NUMBER"; \
                validate = "number"; \
                defaultValue = "1"; \
                expression = QUOTE(_this setVariable [ARR_2(QQGVAR(channel),_value)]); \
            }; \
            class GVAR(connectAtStart) { \
                displayName = CSTRING(attr_connectAtStart); \
                tooltip = CSTRING(attr_connectAtStart_desc); \
                property = QGVAR(connectAtStart); \
                control = "Checkbox"; \
                typeName = "BOOL"; \
                defaultValue = "false"; \
                expression = QUOTE(_this setVariable [ARR_2(QQGVAR(connectAtStart),_value)]); \
            }; \
            class EGVAR(relay,name) { \
                displayName = ECSTRING(relay,attr_name); \
                tooltip = ECSTRING(relay,attr_name_desc); \
                property = QEGVAR(relay,name); \
                control = "Edit"; \
                typeName = "STRING"; \
                defaultValue = "''"; \
                expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(relay,name),_value)]); \
            }; \
            class EGVAR(relay,active) { \
                displayName = ECSTRING(relay,attr_active); \
                tooltip = ECSTRING(relay,attr_active_desc); \
                property = QEGVAR(relay,active); \
                control = "Checkbox"; \
                typeName = "BOOL"; \
                defaultValue = "true"; \
                expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(relay,active),_value)]); \
            }; \
            class EGVAR(relay,mode) { \
                displayName = ECSTRING(relay,attr_mode); \
                tooltip = ECSTRING(relay,attr_mode_desc); \
                property = QEGVAR(relay,mode); \
                control = "Combo"; \
                typeName = "STRING"; \
                defaultValue = "'simple'"; \
                class Values { \
                    class simple { name = ECSTRING(relay,attr_mode_simple); value = "simple"; }; \
                    class tuned  { name = ECSTRING(relay,attr_mode_tuned);  value = "tuned"; }; \
                }; \
                expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(relay,mode),_value)]); \
            }; \
            class EGVAR(relay,preset) { \
                displayName = ECSTRING(relay,attr_preset); \
                tooltip = ECSTRING(relay,attr_preset_desc); \
                property = QEGVAR(relay,preset); \
                control = "Combo"; \
                typeName = "STRING"; \
                defaultValue = "''"; \
                class Values { \
                    class none     { name = ECSTRING(relay,attr_preset_none); value = ""; }; \
                    class default1 { name = "default";  value = "default"; }; \
                    class default2 { name = "default2"; value = "default2"; }; \
                    class default3 { name = "default3"; value = "default3"; }; \
                    class default4 { name = "default4"; value = "default4"; }; \
                }; \
                expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(relay,preset),_value)]); \
            }; \
        }; \
        ace_dragging_canDrag = 1; \
        ace_dragging_dragPosition[] = {0, 1.2, 0}; \
        ace_dragging_canCarry = 1; \
        ace_dragging_carryPosition[] = {0, 1.2, 0}; \
        class ACE_Actions { \
            class ACE_MainActions { \
                displayName = CSTRING(case); \
                selection = ""; \
                distance = 3; \
                condition = "true"; \
                position = "[0, 0, 0.3]"; \
                class EGVAR(relay,check) { \
                    displayName = ECSTRING(relay,check); \
                    condition = "alive _target"; \
                    statement = QUOTE([_target] call EFUNC(relay,checkRelay)); \
                }; \
                class GVAR(connect) { \
                    displayName = CSTRING(connect); \
                    condition = QUOTE([_target] call FUNC(canConnect)); \
                    statement = QUOTE([_target] call FUNC(connect)); \
                    insertChildren = QUOTE([_target] call FUNC(connectChildren)); \
                    icon = "\idi\acre\addons\ace_interact\data\icons\connect.paa"; \
                }; \
                class GVAR(disconnect) { \
                    displayName = CSTRING(disconnect); \
                    condition = QUOTE(!isNull ([_target] call FUNC(getCaseGroundSpike))); \
                    statement = QUOTE([_target] call FUNC(disconnect)); \
                    icon = "\idi\acre\addons\ace_interact\data\icons\disconnect.paa"; \
                }; \
                class GVAR(pack) { \
                    displayName = CSTRING(pack); \
                    condition = "alive _target"; \
                    statement = QUOTE([ARR_2(_player,_target)] call FUNC(pack)); \
                    icon = "\a3\ui_f\data\igui\cfg\actions\take_ca.paa"; \
                }; \
            }; \
        }; \
    }

    RELAY_CASE(sand,Land_PlasticCase_01_medium_F);
    RELAY_CASE(olive,Land_PlasticCase_01_medium_olive_F);
    RELAY_CASE(black,Land_PlasticCase_01_medium_black_F);
};

class CfgEditorSubcategories {
    class GVAR(subcategory) {
        displayName = CSTRING(subcategory);
    };
};
