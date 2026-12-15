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
