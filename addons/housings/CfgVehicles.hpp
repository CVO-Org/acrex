// The housings for relay and base radios: models only, not connected to the relay addon yet.
// Everything in data is made by tools/models/housings/housings.py (shapes and selections: parts.py there).
//   hiddenSelections   metal (metal housings and all mounts), case (the relay case's plastic),
//                      cabinet (the radio cabinet with its trays), lamp
//   animation sources  lid, door: 0 = closed, 1 = open. The cable between the case and its lid follows the lid by itself
//                      handset (desk station, case): 0 = shown, 1 = hidden
//                      cabinet: size_<racks> (box and door), bracket_<racks> (for a mast), post_<racks>, ground (feet):
//                      0 = shown, 1 = hidden; lift: 1 = raised, for the post (acrex_housings_fnc_setRacks, acrex_housings_fnc_setMounting)
//                      mount_<slot>_<radio> and mount_<slot>_empty: 0 = shown, 1 = hidden (acrex_housings_fnc_setRadio)
//                      connector box: socket_<n>, cover_<n>, post, clamps, wall: 0 = shown, 1 = hidden (acrex_housings_fnc_setConnectors)
//   memory points      slot_<slot>_<radio> (the radio's origin), ..._dir (10 cm ahead of it), ..._up (10 cm above it);
//                      action, switch, lamp_point, antenna; station and case: speaker, handset_point; case: antenna_2, lid_grip;
//                      cabinet: door_grip_<racks>, mast (the axis of the mast in the bracket), antenna_2 to antenna_5
//                      (antenna and antenna_<racks> are on the roof of the size with that many racks);
//                      connector box: connector_<n> (end of the cable in this socket), mast (axis of the mast in the clamps), wall_point

#include "macros.hpp"

class CfgVehicles {
    class Static;
    class GVAR(base): Static {
        scope = 1;
        scopeCurator = 1;
        author = ECSTRING(main,author);

        // Static inherits side = 4 (unknown), and Zeus only lists empty objects with side = 3
        side = 3;

        simulation = "house";
        destrType = "DestructNo";
        icon = "iconObject_1x1";
        mapSize = 0.6;
        vehicleClass = "Objects";

        editorCategory = QEGVAR(relay,category);
        editorSubcategory = QGVAR(housings);

        // looks for acrex_housings_fnc_setLook
        GVAR(colours)[] = {"gray", "olive", "black", "sand"};
        GVAR(wears)[] = {"new", "light", "weathered"};
        GVAR(defaultLook)[] = {"gray", "light"};
        // painted selections: {selection, texture (%1 colour, %2 wear), material (%1 wear)}
        GVAR(painted)[] = {METAL_LOOK};

        // racks a cabinet starts with, 0 for housings with a fixed size
        GVAR(racks) = 0;
        // radios that fit, per slot: classes of acrex_housings_radios, each with its own mount in the model
        GVAR(slots)[] = {};
    };

    class GVAR(desk_station): GVAR(base) {
        scope = 1;       // the model only. The one players use: acrex_stations_desk_station
        scopeCurator = 1;
        displayName = CSTRING(desk_station);
        EGVAR(racks,reach) = 20;    // metres to its antenna: it stands in a building, the antenna on the roof (addon racks)
        model = QPATHTOF(data\desk_station.p3d);
        editorPreview = QPATHTOF(data\preview_desk_station.jpg);

        hiddenSelections[] = {"metal", "lamp"};
        hiddenSelectionsTextures[] = {QPATHTOF(data\metal_gray_light_co.paa), LAMP_OFF_TEXTURE};
        hiddenSelectionsMaterials[] = {QPATHTOF(data\metal_light.rvmat), QPATHTOF(data\lamp_off.rvmat)};

        GVAR(slots)[] = {{"prc77", "prc117f", "sem70", "prc152", "prc148"}};

        class AnimationSources {
            MOUNT_SOURCES(1);
            class handset { source = "user"; animPeriod = 0; initPhase = 0; };
        };

        class Attributes {
            LOOK_ATTRIBUTES;
            RADIO_ATTRIBUTE(1);
        };
    };

    class GVAR(relay_case): GVAR(base) {
        scope = 1;       // the model only. The ones players use: acrex_relay_portable_deployed_<colour>
        scopeCurator = 1;
        displayName = CSTRING(relay_case);
        model = QPATHTOF(data\relay_case.p3d);
        editorPreview = QPATHTOF(data\preview_relay_case.jpg);

        GVAR(defaultLook)[] = {"black", "light"};
        GVAR(painted)[] = {METAL_LOOK, CASE_LOOK};

        hiddenSelections[] = {"metal", "case", "lamp"};
        hiddenSelectionsTextures[] = {QPATHTOF(data\metal_black_light_co.paa), QPATHTOF(data\case_black_light_co.paa), LAMP_OFF_TEXTURE};
        hiddenSelectionsMaterials[] = {QPATHTOF(data\metal_light.rvmat), QPATHTOF(data\case_light.rvmat), QPATHTOF(data\lamp_off.rvmat)};

        GVAR(slots)[] = {{"prc77", "prc117f", "sem70", "prc152", "prc148"}};

        class AnimationSources {
            MOUNT_SOURCES(1);
            class lid { source = "user"; animPeriod = 0.8; initPhase = 0; };
            class handset { source = "user"; animPeriod = 0; initPhase = 0; };
        };

        class Attributes {
            LOOK_ATTRIBUTES;
            RADIO_ATTRIBUTE(1);
            CHECK_ATTRIBUTE(open_lid,lid);
        };
    };

    // radio cabinet with 1 to 5 racks, slot 1 is the lowest shelf. The model holds every size, the box's lower edge and the
    // slots are in the same place in all of them; only the mounting on its own post raises the whole box
    class GVAR(cabinet): GVAR(base) {
        scope = 1;       // the model only. The one players use: acrex_stations_cabinet
        scopeCurator = 1;
        displayName = CSTRING(cabinet);
        model = QPATHTOF(data\cabinet.p3d);
        editorPreview = QPATHTOF(data\preview_cabinet.jpg);

        GVAR(racks) = 3;        // the size it starts with, as in AnimationSources
        GVAR(postLift) = 0.85;  // how much higher it hangs on its own post, as in the model (animation source lift)
        GVAR(painted)[] = {CABINET_LOOK};

        hiddenSelections[] = {"cabinet", "lamp"};
        hiddenSelectionsTextures[] = {QPATHTOF(data\cabinet_gray_light_co.paa), LAMP_OFF_TEXTURE};
        hiddenSelectionsMaterials[] = {QPATHTOF(data\cabinet_light.rvmat), QPATHTOF(data\lamp_off.rvmat)};

        GVAR(slots)[] = {CABINET_SLOT, CABINET_SLOT, CABINET_SLOT, CABINET_SLOT, CABINET_SLOT};

        class AnimationSources {
            MOUNT_SOURCES(1);
            MOUNT_SOURCES(2);
            MOUNT_SOURCES(3);
            HIDDEN_MOUNT_SOURCES(4);
            HIDDEN_MOUNT_SOURCES(5);
            SIZE_SOURCES(1,1);
            SIZE_SOURCES(2,1);
            SIZE_SOURCES(3,0);
            SIZE_SOURCES(4,1);
            SIZE_SOURCES(5,1);
            class ground { source = "user"; animPeriod = 0; initPhase = 0; };
            class lift { source = "user"; animPeriod = 0; initPhase = 0; };
            class door { source = "user"; animPeriod = 1; initPhase = 0; };
        };

        class Attributes {
            RACKS_ATTRIBUTE;
            MOUNTING_ATTRIBUTE;
            LOOK_ATTRIBUTES;
            RADIO_ATTRIBUTE(1);
            RADIO_ATTRIBUTE(2);
            RADIO_ATTRIBUTE(3);
            RADIO_ATTRIBUTE(4);
            RADIO_ATTRIBUTE(5);
            CHECK_ATTRIBUTE(open_door,door);
        };
    };

    // connector box for a radio tower: the one in the game is acrex_relay_towers_box
    class GVAR(connector_box): GVAR(base) {
        displayName = CSTRING(connector_box);
        model = QPATHTOF(data\connector_box.p3d);
        GVAR(connectors) = 6;    // places in the model

        hiddenSelections[] = {};

        class AnimationSources {
            CONNECTOR_SOURCES(1);
            CONNECTOR_SOURCES(2);
            CONNECTOR_SOURCES(3);
            CONNECTOR_SOURCES(4);
            CONNECTOR_SOURCES(5);
            CONNECTOR_SOURCES(6);
            class post { source = "user"; animPeriod = 0; initPhase = 0; };
            class clamps { source = "user"; animPeriod = 0; initPhase = 1; };
            class wall { source = "user"; animPeriod = 0; initPhase = 1; };
        };
    };
};

class CfgEditorSubcategories {
    class GVAR(housings) {
        displayName = CSTRING(housings);
    };
};
