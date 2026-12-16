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

    // the deployed case, with the model of acrex_housings. One universal case per colour: the mount in its slot follows the
    // radio that is put in. And fixed ones that take only one kind of radio (GVAR(radioClass))
    class EGVAR(housings,relay_case);
    class GVAR(base): EGVAR(housings,relay_case) {
        scope = 1;
        scopeCurator = 1;
        editorSubcategory = QGVAR(subcategory);
        GVAR(isCase) = 1;
        GVAR(radioClass) = "";
        class EventHandlers {
            class CBA_Extended_EventHandlers: CBA_Extended_EventHandlers {};
        };
        class Attributes {
            class GVAR(radio) {
                displayName = CSTRING(attr_radio);
                tooltip = CSTRING(attr_radio_desc);
                property = QGVAR(radio);
                control = "Combo";
                typeName = "STRING";
                defaultValue = "''";
                expression = QUOTE(_this setVariable [ARR_2(QQGVAR(radio),_value)]; [_this] call FUNC(show3DEN));
                class Values {
                    class none   { name = CSTRING(attr_radio_none); value = ""; };
                    class prc117 { name = "AN/PRC-117F"; value = "ACRE_PRC117F"; };
                    class prc152 { name = "AN/PRC-152"; value = "ACRE_PRC152"; };
                    class prc148 { name = "AN/PRC-148"; value = "ACRE_PRC148"; };
                };
            };
            class GVAR(channel) {
                displayName = CSTRING(attr_channel);
                tooltip = ECSTRING(relay,attr_channel_desc);
                property = QGVAR(channel);
                control = "EditShort";
                typeName = "NUMBER";
                validate = "number";
                defaultValue = "1";
                expression = QUOTE(_this setVariable [ARR_2(QQGVAR(channel),_value)]);
            };
            class GVAR(lidOpen) {
                displayName = CSTRING(attr_lidOpen);
                tooltip = CSTRING(attr_lidOpen_desc);
                property = QGVAR(lidOpen);
                control = "Checkbox";
                typeName = "BOOL";
                defaultValue = "false";
                expression = QUOTE(_this setVariable [ARR_3(QQGVAR(lidOpen),_value,true)]; [_this] call FUNC(show3DEN));
            };
            class GVAR(connectAtStart) {
                displayName = CSTRING(attr_connectAtStart);
                tooltip = CSTRING(attr_connectAtStart_desc);
                property = QGVAR(connectAtStart);
                control = "Checkbox";
                typeName = "BOOL";
                defaultValue = "false";
                expression = QUOTE(_this setVariable [ARR_2(QQGVAR(connectAtStart),_value)]);
            };
            class EGVAR(relay,name) {
                displayName = ECSTRING(relay,attr_name);
                tooltip = ECSTRING(relay,attr_name_desc);
                property = QEGVAR(relay,name);
                control = "Edit";
                typeName = "STRING";
                defaultValue = "''";
                expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(relay,name),_value)]);
            };
            class EGVAR(relay,active) {
                displayName = ECSTRING(relay,attr_active);
                tooltip = ECSTRING(relay,attr_active_desc);
                property = QEGVAR(relay,active);
                control = "Checkbox";
                typeName = "BOOL";
                defaultValue = "true";
                expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(relay,active),_value)]);
            };
            class EGVAR(relay,mode) {
                displayName = ECSTRING(relay,attr_mode);
                tooltip = ECSTRING(relay,attr_mode_desc);
                property = QEGVAR(relay,mode);
                control = "Combo";
                typeName = "STRING";
                defaultValue = "'simple'";
                class Values {
                    class simple { name = ECSTRING(relay,attr_mode_simple); value = "simple"; };
                    class tuned  { name = ECSTRING(relay,attr_mode_tuned);  value = "tuned"; };
                };
                expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(relay,mode),_value)]);
            };
            class EGVAR(relay,preset) {
                displayName = ECSTRING(relay,attr_preset);
                tooltip = ECSTRING(relay,attr_preset_desc);
                property = QEGVAR(relay,preset);
                control = "Combo";
                typeName = "STRING";
                defaultValue = "''";
                class Values {
                    class none     { name = ECSTRING(relay,attr_preset_none); value = ""; };
                    class default1 { name = "default";  value = "default"; };
                    class default2 { name = "default2"; value = "default2"; };
                    class default3 { name = "default3"; value = "default3"; };
                    class default4 { name = "default4"; value = "default4"; };
                };
                expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(relay,preset),_value)]);
            };
        };
        ace_dragging_canDrag = 1;
        ace_dragging_dragPosition[] = {0, 1.2, 0};
        ace_dragging_canCarry = 1;
        ace_dragging_carryPosition[] = {0, 1.2, 0};
        class ACE_Actions {
            class ACE_MainActions {
                displayName = CSTRING(case);
                selection = "";
                distance = 3;
                condition = "true";
                position = "[0, 0, 0.3]";
                class GVAR(openLid) {
                    displayName = CSTRING(openLid);
                    condition = QUOTE(alive _target && { !(_target getVariable [ARR_2(QQGVAR(lidOpen),false)]) });
                    statement = QUOTE([ARR_2(_target,true)] call FUNC(setLid));
                    icon = "\a3\ui_f\data\igui\cfg\actions\open_door_ca.paa";
                };
                class GVAR(closeLid) {
                    displayName = CSTRING(closeLid);
                    condition = QUOTE(alive _target && { _target getVariable [ARR_2(QQGVAR(lidOpen),false)] });
                    statement = QUOTE([ARR_2(_target,false)] call FUNC(setLid));
                    icon = "\a3\ui_f\data\igui\cfg\actions\open_door_ca.paa";
                };
                // instead of ACRE2's own action of the same name (acrex_relay_portable_fnc_rackActions)
                class acre_sys_rack_racks {
                    displayName = "$STR_ACRE_sys_rack_Racks";
                    condition = "alive _target";
                    statement = "";
                    insertChildren = QUOTE([ARR_2(_target,_player)] call FUNC(rackActions));
                    icon = "\idi\acre\addons\ace_interact\data\icons\rack3.paa";
                };
                class EGVAR(relay,check) {
                    displayName = ECSTRING(relay,check);
                    condition = "alive _target";
                    statement = QUOTE([_target] call EFUNC(relay,checkRelay));
                };
                class GVAR(connect) {
                    displayName = CSTRING(connect);
                    condition = QUOTE([_target] call FUNC(canConnect));
                    statement = QUOTE([_target] call FUNC(connect));
                    insertChildren = QUOTE([_target] call FUNC(connectChildren));
                    icon = "\idi\acre\addons\ace_interact\data\icons\connect.paa";
                };
                class GVAR(disconnect) {
                    displayName = CSTRING(disconnect);
                    condition = QUOTE(!isNull ([_target] call FUNC(getCaseGroundSpike)));
                    statement = QUOTE([_target] call FUNC(disconnect));
                    icon = "\idi\acre\addons\ace_interact\data\icons\disconnect.paa";
                };
                class GVAR(pack) {
                    displayName = CSTRING(pack);
                    condition = "alive _target";
                    statement = QUOTE([ARR_2(_player,_target)] call FUNC(pack));
                    icon = "\a3\ui_f\data\igui\cfg\actions\take_ca.paa";
                };
            };
        };
    };

    #define RELAY_CASE(COLOUR) \
    class GVAR(DOUBLES(deployed,COLOUR)): GVAR(base) { \
        scope = 2; \
        scopeCurator = 2; \
        displayName = CSTRING(DOUBLES(deployed,COLOUR)); \
        editorPreview = QPATHTOF(data\DOUBLES(preview,COLOUR).jpg); \
        EGVAR(housings,defaultLook)[] = {QUOTE(COLOUR), "light"}; \
        hiddenSelectionsTextures[] = {QPATHTOEF(housings,data\DOUBLES(metal,COLOUR)_light_co.paa), QPATHTOEF(housings,data\DOUBLES(case,COLOUR)_light_co.paa), "#(argb,8,8,3)color(0.06,0.09,0.03,1,CO)"}; \
        GVAR(item) = QGVAR(DOUBLES(case,COLOUR)); \
    }

    RELAY_CASE(sand);
    RELAY_CASE(olive);
    RELAY_CASE(black);
    RELAY_CASE(gray);

    // a case for one kind of radio. 3DEN only shows the attributes that stand in the class itself, so the others are named
    // again. RADIO as in acrex_housings_radios, its name, its ACRE2 class
    #define FIXED_RELAY_CASE(COLOUR,RADIO,NAME,CLASS) \
    class GVAR(TRIPLES(deployed,RADIO,COLOUR)): GVAR(DOUBLES(deployed,COLOUR)) { \
        displayName = CSTRING(TRIPLES(deployed,RADIO,COLOUR)); \
        GVAR(item) = QGVAR(TRIPLES(case,RADIO,COLOUR)); \
        GVAR(radioClass) = CLASS; \
        class Attributes: Attributes { \
            class GVAR(radio): GVAR(radio) { \
                class Values { \
                    class none { name = CSTRING(attr_radio_none); value = ""; }; \
                    class RADIO { name = NAME; value = CLASS; }; \
                }; \
            }; \
            class GVAR(channel): GVAR(channel) {}; \
            class GVAR(lidOpen): GVAR(lidOpen) {}; \
            class GVAR(connectAtStart): GVAR(connectAtStart) {}; \
            class EGVAR(relay,name): EGVAR(relay,name) {}; \
            class EGVAR(relay,active): EGVAR(relay,active) {}; \
            class EGVAR(relay,mode): EGVAR(relay,mode) {}; \
            class EGVAR(relay,preset): EGVAR(relay,preset) {}; \
        }; \
    }
    #define FIXED_RELAY_CASES(COLOUR) \
    FIXED_RELAY_CASE(COLOUR,prc117f,"AN/PRC-117F","ACRE_PRC117F"); \
    FIXED_RELAY_CASE(COLOUR,prc152,"AN/PRC-152","ACRE_PRC152"); \
    FIXED_RELAY_CASE(COLOUR,prc148,"AN/PRC-148","ACRE_PRC148")

    FIXED_RELAY_CASES(olive);
};

class CfgEditorSubcategories {
    class GVAR(subcategory) {
        displayName = CSTRING(subcategory);
    };
};
