#include "checkActions.hpp"

class CfgVehicles {
    // the radio a player has in use: ACE self interaction > ACRE2's submenu of the radios
    class Man;
    class CAManBase: Man {
        class ACE_SelfActions {
            class ACRE_Interact {
                class GVAR(radioCheck) {
                    displayName = CSTRING(radioCheck);
                    condition = QUOTE([ARR_2(_player,QQUOTE(network))] call FUNC(canCheck) && { ([] call acre_api_fnc_getCurrentRadio) isNotEqualTo '' } && { !([_player] call acre_api_fnc_isBroadcasting) });
                    exceptions[] = {"isNotInside", "isNotSitting"};
                    statement = "";
                    icon = "\a3\ui_f\data\igui\cfg\simpletasks\types\radio_ca.paa";
                    CHECK_ACTION(direct,network,checkDirect);
                    CHECK_ACTION(chained,network,checkChained);
                };
            };
        };
    };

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

                class GVAR(check) {
                    displayName = CSTRING(check);
                    condition = QUOTE(alive (_target getVariable [ARR_2(QQGVAR(relayObject),objNull)]));
                    statement = QUOTE([_target getVariable [ARR_2(QQGVAR(relayObject),objNull)]] call FUNC(checkRelay));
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
            {"ACRE_VRC103", "ACRE_PRC117F"},
            {"ACRE_VRC103", "ACRE_PRC117F"}
        };
        GVAR(rackObject) = QGVAR(terminal);
        GVAR(rackOffset)[] = {4, -6};    // between two legs, they stand at about 7 m

        #define RELAY_THREE_RADIOS
        #include "relayObject.hpp"
        #undef RELAY_THREE_RADIOS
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
