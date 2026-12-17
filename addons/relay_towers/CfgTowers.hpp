// The towers that get a connector box. Other mods can add theirs to this list; the class names are free.
//   model          file name of the tower's model: towers of the terrain don't always have a config class
//   className      config class, to find the ones placed in 3DEN
//   antennaHeight  tip of the antenna above the tower's position, in metres
//   racks          this many Radio Station Racks can be connected at the same time
//   boxPosition[]  place of the box, in the tower's model space (worldToModel), in metres; its height doesn't count, the box
//                  stands on the ground. Empty: beside the tower, worked out from its size (acrex_relay_towers_fnc_getBoxPlace).
//                  To be looked at: no place is set by hand yet
class GVAR(towers) {
    // defaults, no tower itself: it has no model
    class base {
        model = "";
        className = "";
        antennaHeight = 20;
        racks = 5;
        boxPosition[] = {};
    };
    class TTowerBig_1: base {
        model = "ttowerbig_1_f.p3d";
        className = "Land_TTowerBig_1_F";
        antennaHeight = 40;
    };
    class TTowerBig_2: base {
        model = "ttowerbig_2_f.p3d";
        className = "Land_TTowerBig_2_F";
        antennaHeight = 48;
    };
    class TTowerSmall_1: base {
        model = "ttowersmall_1_f.p3d";
        className = "Land_TTowerSmall_1_F";
        antennaHeight = 12;
    };
    class TTowerSmall_2: base {
        model = "ttowersmall_2_f.p3d";
        className = "Land_TTowerSmall_2_F";
        antennaHeight = 16;
    };
    class Communication: base {
        model = "communication_f.p3d";
        className = "Land_Communication_F";
        antennaHeight = 30;
    };
};
