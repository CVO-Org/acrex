// The housings for relay and base radios: models only, not connected to the relay addon yet.
// Everything in data is made by tools/models/housings/housings.py (shapes and selections: parts.py there).
//   hiddenSelections   metal (metal housings and all mounts), case (the relay case's plastic),
//                      cabinet (mast and tower cabinet with their trays), lamp
//   animation sources  lid, door: 0 = closed, 1 = open; post: 0 = shown, 1 = hidden
//                      mount_<slot>_<radio> and mount_<slot>_empty: 0 = shown, 1 = hidden (acrex_housings_fnc_setRadio)
//   memory points      slot_<slot>_<radio> (the radio's origin), ..._dir (10 cm ahead of it), ..._up (10 cm above it);
//                      action, switch, lamp_point, antenna; station: speaker, handset_point; case: antenna_2, lid_grip;
//                      cabinets: door_grip; tower: antenna_2, antenna_3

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

        editorCategory = QGVAR(category);
        editorSubcategory = QGVAR(housings);

        // looks for acrex_housings_fnc_setLook
        GVAR(colours)[] = {"gray", "olive", "black", "sand"};
        GVAR(wears)[] = {"new", "light", "weathered"};
        GVAR(defaultLook)[] = {"gray", "light"};
        // painted selections: {selection, texture (%1 colour, %2 wear), material (%1 wear)}
        GVAR(painted)[] = {METAL_LOOK};

        // radios that fit, per slot: classes of acrex_housings_radios, each with its own mount in the model
        GVAR(slots)[] = {};
    };

    class GVAR(desk_station): GVAR(base) {
        scope = 2;
        scopeCurator = 2;
        displayName = CSTRING(desk_station);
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
        scope = 2;
        scopeCurator = 2;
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
        };

        class Attributes {
            LOOK_ATTRIBUTES;
            RADIO_ATTRIBUTE(1);
            CHECK_ATTRIBUTE(open_lid,lid);
        };
    };

    // box on a post (the post's axis is the object's position); without the post it can hang on a mast that is already there
    class GVAR(mast_cabinet): GVAR(base) {
        scope = 2;
        scopeCurator = 2;
        displayName = CSTRING(mast_cabinet);
        model = QPATHTOF(data\mast_cabinet.p3d);
        editorPreview = QPATHTOF(data\preview_mast_cabinet.jpg);

        GVAR(painted)[] = {CABINET_LOOK};

        hiddenSelections[] = {"cabinet", "lamp"};
        hiddenSelectionsTextures[] = {QPATHTOF(data\cabinet_gray_light_co.paa), LAMP_OFF_TEXTURE};
        hiddenSelectionsMaterials[] = {QPATHTOF(data\cabinet_light.rvmat), QPATHTOF(data\lamp_off.rvmat)};

        GVAR(slots)[] = {{"prc77", "prc117f", "sem70", "prc152", "prc148"}};

        class AnimationSources {
            MOUNT_SOURCES(1);
            class door { source = "user"; animPeriod = 1; initPhase = 0; };
            class post { source = "user"; animPeriod = 0; initPhase = 0; };
        };

        class Attributes {
            LOOK_ATTRIBUTES;
            RADIO_ATTRIBUTE(1);
            CHECK_ATTRIBUTE(open_door,door);
            CHECK_ATTRIBUTE(no_post,post);
        };
    };

    // for a tower's platform; slot 1 is the lowest shelf
    class GVAR(tower_cabinet): GVAR(base) {
        scope = 2;
        scopeCurator = 2;
        displayName = CSTRING(tower_cabinet);
        model = QPATHTOF(data\tower_cabinet.p3d);
        editorPreview = QPATHTOF(data\preview_tower_cabinet.jpg);

        GVAR(painted)[] = {CABINET_LOOK};

        hiddenSelections[] = {"cabinet", "lamp"};
        hiddenSelectionsTextures[] = {QPATHTOF(data\cabinet_gray_light_co.paa), LAMP_OFF_TEXTURE};
        hiddenSelectionsMaterials[] = {QPATHTOF(data\cabinet_light.rvmat), QPATHTOF(data\lamp_off.rvmat)};

        GVAR(slots)[] = {
            {"prc77", "prc117f", "sem70", "prc152", "prc148"},
            {"prc77", "prc117f", "sem70", "prc152", "prc148"},
            {"prc77", "prc117f", "sem70", "prc152", "prc148"}
        };

        class AnimationSources {
            MOUNT_SOURCES(1);
            MOUNT_SOURCES(2);
            MOUNT_SOURCES(3);
            class door { source = "user"; animPeriod = 1; initPhase = 0; };
        };

        class Attributes {
            LOOK_ATTRIBUTES;
            RADIO_ATTRIBUTE(1);
            RADIO_ATTRIBUTE(2);
            RADIO_ATTRIBUTE(3);
            CHECK_ATTRIBUTE(open_door,door);
        };
    };
};

class CfgEditorCategories {
    class GVAR(category) {
        displayName = CSTRING(category);
    };
};

class CfgEditorSubcategories {
    class GVAR(housings) {
        displayName = CSTRING(housings);
    };
};
