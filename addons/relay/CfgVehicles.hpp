class CfgVehicles {
    class Land_TTowerSmall_1_F;
    class Land_TTowerBig_1_F;
    class Land_DataTerminal_01_F;

    // carries the racks at the foot of a relay (acrex_relay_fnc_createRackObject); own class for the ACE actions
    class GVAR(terminal): Land_DataTerminal_01_F {
        scope = 1;
        scopeCurator = 0;
        displayName = CSTRING(relay);

        XEH_ENABLED;

        class ACE_Actions {
            class ACE_MainActions {
                displayName = CSTRING(relay);
                selection = "";
                distance = 4;
                condition = "true";
                position = "[0,0,0.5]";

                class GVAR(switchOff) {
                    displayName = CSTRING(switchOff);
                    condition = QUOTE([_target getVariable [ARR_2(QQGVAR(relayObject),objNull)]] call FUNC(isRelayActive));
                    statement = QUOTE([ARR_2(_target getVariable [ARR_2(QQGVAR(relayObject),objNull)],false)] call FUNC(switchRelay));
                };
                class GVAR(switchOn) {
                    displayName = CSTRING(switchOn);
                    condition = QUOTE(alive (_target getVariable [ARR_2(QQGVAR(relayObject),objNull)]) && {!([_target getVariable [ARR_2(QQGVAR(relayObject),objNull)]] call FUNC(isRelayActive))});
                    statement = QUOTE([ARR_2(_target getVariable [ARR_2(QQGVAR(relayObject),objNull)],true)] call FUNC(switchRelay));
                };
            };
        };
    };

    // placeholders on vanilla towers; own models later (#5)
    // racks on a low object at the foot (rackObject, rackOffset): ACRE2 measures the rack access to the model centre,
    // which on the towers is out of reach from the ground (#3, #5)
    class GVAR(medium): Land_TTowerSmall_1_F {
        scope = 2;
        scopeCurator = 2;
        displayName = CSTRING(medium);
        editorCategory = QGVAR(category);
        editorSubcategory = QGVAR(relays);

        GVAR(isRelay) = 1;
        GVAR(antenna) = "ACRE_643CM_VHF_TNC";
        GVAR(antennaHeight) = 12;
        GVAR(power) = 5000;
        GVAR(powerFactor) = 1;
        GVAR(racks)[] = {
            {"ACRE_VRC103", "ACRE_PRC117F"}
        };
        GVAR(rackObject) = QGVAR(terminal);
        GVAR(rackOffset)[] = {3, -3};

        #include "relayObject.hpp"
    };

    class GVAR(large): Land_TTowerBig_1_F {
        scope = 2;
        scopeCurator = 2;
        displayName = CSTRING(large);
        editorCategory = QGVAR(category);
        editorSubcategory = QGVAR(relays);

        GVAR(isRelay) = 1;
        GVAR(antenna) = "ACRE_643CM_VHF_TNC";
        GVAR(antennaHeight) = 40;
        GVAR(power) = 20000;
        GVAR(powerFactor) = 2;
        GVAR(racks)[] = {
            {"ACRE_VRC103", "ACRE_PRC117F"},
            {"ACRE_VRC103", "ACRE_PRC117F"}
        };
        GVAR(rackObject) = QGVAR(terminal);
        GVAR(rackOffset)[] = {6, -6};

        #include "relayObject.hpp"
    };
};

class CfgEditorCategories {
    class GVAR(category) {
        displayName = CSTRING(category);
    };
};

class CfgEditorSubcategories {
    class GVAR(relays) {
        displayName = CSTRING(subcategory);
    };
};
