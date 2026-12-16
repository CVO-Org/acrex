// Stationary Radio Station Racks: the models of acrex_housings with the racks of the addon racks.
#include "\zrn\acrex\addons\racks\attributes.hpp"
#include "\zrn\acrex\addons\relay\checkActions.hpp"

class CBA_Extended_EventHandlers;

class CfgVehicles {
    class EGVAR(housings,base);
    class EGVAR(housings,desk_station): EGVAR(housings,base) {
        class Attributes {
            class EGVAR(housings,colour);
            class EGVAR(housings,wear);
        };
    };
    // one radio on a low metal housing, no lid: everything is always in reach. The vehicle antenna of ACRE2's rack as the internal one,
    // and 20 m of cable to an external one (acrex_racks_reach of the model's class)
    class GVAR(desk_station): EGVAR(housings,desk_station) {
        scope = 2;
        scopeCurator = 2;
        displayName = ECSTRING(housings,desk_station);
        editorSubcategory = QEGVAR(racks,subcategory);

        EGVAR(racks,slots) = 1;
        EGVAR(racks,allowedRadios)[] = {};  // all
        EGVAR(racks,antenna) = "rack";
        EGVAR(racks,cablePoint) = "antenna";
        EGVAR(racks,speaker) = "speaker";
        EGVAR(racks,showRadio) = QEFUNC(housings,showRadioClass);

        class EventHandlers {
            class CBA_Extended_EventHandlers: CBA_Extended_EventHandlers {};
        };

        class Attributes: Attributes {
            // attributes of the base class have to be named here, as in the game's own modules
            class EGVAR(housings,colour): EGVAR(housings,colour) {};
            class EGVAR(housings,wear): EGVAR(housings,wear) {};
            delete EGVAR(housings,radio_1);     // looks only: the rack shows the radio it has
            RACK_SLOT_ATTRIBUTES(1);
            RACK_SPEAKER_ATTRIBUTES(1);
            RACK_ALLOW_ATTRIBUTES;
            RACK_ATTRIBUTES;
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
                expression = QUOTE(_this setVariable [ARR_3(QQEGVAR(relay,mode),_value,true)]);
            };
        };

        class ACE_Actions {
            class ACE_MainActions {
                displayName = ECSTRING(housings,desk_station);
                selection = "";
                distance = 3;
                condition = "true";
                position = "[0, 0, 0.2]";
                RACK_ACTIONS;
                CHECK_ACTIONS;
            };
        };
    };
};
