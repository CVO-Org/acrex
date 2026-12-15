// shared by every relay object class (CfgVehicles.hpp)

// CBA disables its event handlers for all Static objects (towers included); switch them on for the relay classes,
// as CBA does for its own masts: the init comes from Extended_InitPost_EventHandlers (XEH\CfgXEH.hpp)
XEH_ENABLED;

// start values, read once by the server (fnc_initRelayObject): the expressions set them there, without a broadcast.
// Scripts ask acrex_relay_fnc_isRelayActive for the current state.
class Attributes {
    class GVAR(name) {
        displayName = CSTRING(attr_name);
        tooltip = CSTRING(attr_name_desc);
        property = QGVAR(name);
        control = "Edit";
        typeName = "STRING";
        defaultValue = "''";
        expression = QUOTE(_this setVariable [ARR_2(QQGVAR(name),_value)]);
    };
    class GVAR(active) {
        displayName = CSTRING(attr_active);
        tooltip = CSTRING(attr_active_desc);
        property = QGVAR(active);
        control = "Checkbox";
        typeName = "BOOL";
        defaultValue = "true";
        expression = QUOTE(_this setVariable [ARR_2(QQGVAR(active),_value)]);
    };
    class GVAR(mode) {
        displayName = CSTRING(attr_mode);
        tooltip = CSTRING(attr_mode_desc);
        property = QGVAR(mode);
        control = "Combo";
        typeName = "STRING";
        defaultValue = "'simple'";
        class Values {
            class simple { name = CSTRING(attr_mode_simple); value = "simple"; };
            class tuned  { name = CSTRING(attr_mode_tuned);  value = "tuned"; };
        };
        expression = QUOTE(_this setVariable [ARR_2(QQGVAR(mode),_value)]);
    };
    class GVAR(preset) {
        displayName = CSTRING(attr_preset);
        tooltip = CSTRING(attr_preset_desc);
        property = QGVAR(preset);
        control = "Combo";
        typeName = "STRING";
        defaultValue = "''";
        class Values {
            class none     { name = CSTRING(attr_preset_none); value = ""; };
            class default1 { name = "default";  value = "default"; };
            class default2 { name = "default2"; value = "default2"; };
            class default3 { name = "default3"; value = "default3"; };
            class default4 { name = "default4"; value = "default4"; };
        };
        expression = QUOTE(_this setVariable [ARR_2(QQGVAR(preset),_value)]);
    };
    // one pair per rack in acrex_relay_racks (acrex_relay_fnc_getRelayRacks)
    class GVAR(radio1) {
        displayName = CSTRING(attr_radio1);
        tooltip = CSTRING(attr_radio_desc);
        property = QGVAR(radio1);
        control = "Combo";
        typeName = "STRING";
        defaultValue = "'ACRE_PRC117F'";
        class Values {
            class none    { name = CSTRING(attr_radio_none); value = ""; };
            class prc117f { name = "AN/PRC-117F"; value = "ACRE_PRC117F"; };
            class prc152  { name = "AN/PRC-152"; value = "ACRE_PRC152"; };
            class prc148  { name = "AN/PRC-148"; value = "ACRE_PRC148"; };
        };
        expression = QUOTE(_this setVariable [ARR_2(QQGVAR(radio1),_value)]);
    };
    class GVAR(channel1) {
        displayName = CSTRING(attr_channel1);
        tooltip = CSTRING(attr_channel_desc);
        property = QGVAR(channel1);
        control = "EditShort";
        typeName = "NUMBER";
        validate = "number";
        defaultValue = "1";
        expression = QUOTE(_this setVariable [ARR_2(QQGVAR(channel1),_value)]);
    };
#ifdef RELAY_THREE_RADIOS
    class GVAR(radio2) {
        displayName = CSTRING(attr_radio2);
        tooltip = CSTRING(attr_radio_desc);
        property = QGVAR(radio2);
        control = "Combo";
        typeName = "STRING";
        defaultValue = "'ACRE_PRC117F'";
        class Values {
            class none    { name = CSTRING(attr_radio_none); value = ""; };
            class prc117f { name = "AN/PRC-117F"; value = "ACRE_PRC117F"; };
            class prc152  { name = "AN/PRC-152"; value = "ACRE_PRC152"; };
            class prc148  { name = "AN/PRC-148"; value = "ACRE_PRC148"; };
        };
        expression = QUOTE(_this setVariable [ARR_2(QQGVAR(radio2),_value)]);
    };
    class GVAR(channel2) {
        displayName = CSTRING(attr_channel2);
        tooltip = CSTRING(attr_channel_desc);
        property = QGVAR(channel2);
        control = "EditShort";
        typeName = "NUMBER";
        validate = "number";
        defaultValue = "2";
        expression = QUOTE(_this setVariable [ARR_2(QQGVAR(channel2),_value)]);
    };
    class GVAR(radio3) {
        displayName = CSTRING(attr_radio3);
        tooltip = CSTRING(attr_radio_desc);
        property = QGVAR(radio3);
        control = "Combo";
        typeName = "STRING";
        defaultValue = "'ACRE_PRC117F'";
        class Values {
            class none    { name = CSTRING(attr_radio_none); value = ""; };
            class prc117f { name = "AN/PRC-117F"; value = "ACRE_PRC117F"; };
            class prc152  { name = "AN/PRC-152"; value = "ACRE_PRC152"; };
            class prc148  { name = "AN/PRC-148"; value = "ACRE_PRC148"; };
        };
        expression = QUOTE(_this setVariable [ARR_2(QQGVAR(radio3),_value)]);
    };
    class GVAR(channel3) {
        displayName = CSTRING(attr_channel3);
        tooltip = CSTRING(attr_channel_desc);
        property = QGVAR(channel3);
        control = "EditShort";
        typeName = "NUMBER";
        validate = "number";
        defaultValue = "3";
        expression = QUOTE(_this setVariable [ARR_2(QQGVAR(channel3),_value)]);
    };
#endif
};

class ACE_Actions {
    class ACE_MainActions {
        displayName = CSTRING(relay);
        selection = "";
        distance = 10;
        condition = "true";
        position = QUOTE(_target worldToModel ASLToAGL ((getPosASL _target) vectorAdd [ARR_3(0,0,1.2)]));

        class GVAR(check) {
            displayName = CSTRING(check);
            condition = "alive _target";
            statement = QUOTE([_target] call FUNC(checkRelay));
        };
    };
};
