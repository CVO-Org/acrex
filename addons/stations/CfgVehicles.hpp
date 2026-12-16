// Stationary Radio Station Racks: the models of acrex_housings with the racks of the addon racks.
#include "\zrn\acrex\addons\racks\attributes.hpp"
#include "\zrn\acrex\addons\relay\checkActions.hpp"

class CBA_Extended_EventHandlers;

// radio and channel of a slot of the cabinet
#define CABINET_RADIO_ATTRIBUTES(SLOT) RACK_RADIO_ATTRIBUTES(SLOT,attr_radio##SLOT,attr_channel##SLOT)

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

    // 1 to 5 radios for relaying: no Radio Operator Mode, so no speaker and nobody talks over it. Its radios use the antenna they have
    // when carried, until it is connected to an external one
    class EGVAR(housings,cabinet): EGVAR(housings,base) {
        class Attributes {
            class EGVAR(housings,racks);
            class EGVAR(housings,mounting);
            class EGVAR(housings,colour);
            class EGVAR(housings,wear);
            class EGVAR(housings,open_door);
        };
    };
    class GVAR(cabinet): EGVAR(housings,cabinet) {
        scope = 2;
        scopeCurator = 2;
        displayName = ECSTRING(housings,cabinet);
        editorSubcategory = QEGVAR(racks,subcategory);

        EGVAR(racks,slots) = 3;     // the size of the model at the start
        EGVAR(racks,maxSlots) = 5;
        EGVAR(racks,showSize) = QEFUNC(housings,setRacks);
        EGVAR(racks,modes)[] = {"relay"};
        EGVAR(racks,allowedRadios)[] = {};  // all
        EGVAR(racks,antenna) = "radio";
        EGVAR(racks,cablePoints)[] = {"antenna", "antenna_2", "antenna_3", "antenna_4", "antenna_5"};   // on the roof of each size
        EGVAR(racks,showRadio) = QEFUNC(housings,showRadioClass);

        class EventHandlers {
            class CBA_Extended_EventHandlers: CBA_Extended_EventHandlers {};
        };

        class Attributes: Attributes {
            class EGVAR(housings,racks): EGVAR(housings,racks) {
                tooltip = CSTRING(cabinet_racks_desc);
                expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(racks,start_slots),_value)]; [ARR_2(_this,_value)] call EFUNC(housings,setRacks));
            };
            class EGVAR(housings,mounting): EGVAR(housings,mounting) {};
            class EGVAR(housings,colour): EGVAR(housings,colour) {};
            class EGVAR(housings,wear): EGVAR(housings,wear) {};
            class EGVAR(housings,open_door): EGVAR(housings,open_door) {};
            // looks only: the rack shows the radios it has
            delete EGVAR(housings,radio_1);
            delete EGVAR(housings,radio_2);
            delete EGVAR(housings,radio_3);
            delete EGVAR(housings,radio_4);
            delete EGVAR(housings,radio_5);
            CABINET_RADIO_ATTRIBUTES(1);
            CABINET_RADIO_ATTRIBUTES(2);
            CABINET_RADIO_ATTRIBUTES(3);
            CABINET_RADIO_ATTRIBUTES(4);
            CABINET_RADIO_ATTRIBUTES(5);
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
                displayName = ECSTRING(housings,cabinet);
                selection = "";
                distance = 4;
                condition = "true";
                // at the door, at a height every size has; on its own post the cabinet hangs higher
                position = QUOTE([ARR_3(0,0.2,0.5 + 0.85 * parseNumber (_target getVariable [ARR_2(QQEGVAR(housings,mounting),'')] == 'post'))]);
                RACK_ACTIONS;
                CHECK_ACTIONS;
                class GVAR(openDoor) {
                    displayName = CSTRING(openDoor);
                    condition = "alive _target && { _target animationSourcePhase 'door' < 0.5 }";
                    statement = "_target animateSource ['door', 1]";
                    icon = "\a3\ui_f\data\igui\cfg\actions\open_door_ca.paa";
                };
                class GVAR(closeDoor) {
                    displayName = CSTRING(closeDoor);
                    condition = "alive _target && { _target animationSourcePhase 'door' >= 0.5 }";
                    statement = "_target animateSource ['door', 0]";
                    icon = "\a3\ui_f\data\igui\cfg\actions\open_door_ca.paa";
                };
            };
        };
    };
};
