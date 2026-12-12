// shared by every relay object class (CfgVehicles.hpp)
class EventHandlers {
    init = QUOTE(_this call FUNC(initRelayObject));
};

class Attributes {
    class GVAR(active) {
        displayName = CSTRING(attr_active);
        tooltip = CSTRING(attr_active_desc);
        property = QGVAR(active);
        control = "Checkbox";
        typeName = "BOOL";
        defaultValue = "true";
        expression = QUOTE(_this setVariable [ARR_3(QQGVAR(active),_value,true)]);
    };
    class GVAR(preset) {
        displayName = CSTRING(attr_preset);
        tooltip = CSTRING(attr_preset_desc);
        property = QGVAR(preset);
        control = "Edit";
        typeName = "STRING";
        defaultValue = "''";
        expression = QUOTE(_this setVariable [ARR_3(QQGVAR(preset),_value,true)]);
    };
};

class ACE_Actions {
    class ACE_MainActions {
        displayName = CSTRING(relay);
        selection = "";
        distance = 10;
        condition = "true";
        position = QUOTE(_target worldToModel ASLToAGL ((getPosASL _target) vectorAdd [ARR_3(0,0,1.2)]));

        class GVAR(switchOff) {
            displayName = CSTRING(switchOff);
            condition = QUOTE([_target] call FUNC(isRelayActive));
            statement = QUOTE([ARR_2(_target,false)] call FUNC(switchRelay));
        };
        class GVAR(switchOn) {
            displayName = CSTRING(switchOn);
            condition = QUOTE(alive _target && {!([_target] call FUNC(isRelayActive))});
            statement = QUOTE([ARR_2(_target,true)] call FUNC(switchRelay));
        };
    };
};
