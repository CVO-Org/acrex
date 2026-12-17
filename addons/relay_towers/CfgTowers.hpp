// The towers that get a connector box. Other mods can add theirs to this list; the class names are free.
//   model          file name of the tower's model: towers of the terrain don't always have a config class
//   className      config class, to find the ones placed in 3DEN
//   antennaHeight  tip of the antenna above the tower's position, in metres
//   racks          this many Radio Station Racks can be connected at the same time, 1 to 6: the box has as many sockets. Mission
//                  makers can change it with the CBA setting acrex_relay_towers_set_racks_<class name>
//   mounting       what the box hangs on: "post" (its own), "mast" (clamps on a mast of the tower, about 9 cm thick), "wall" or "none"
//   boxPosition[]  place of the box, in the tower's model space (worldToModel), in metres; its height doesn't count, the box
//                  stands on the ground. Empty: beside the tower, worked out from its size (acrex_relay_towers_fnc_getBoxPlace).
//                  On a mast: 16.5 cm in front of the mast's axis
//   boxDir         direction the box's front faces, in degrees clockwise from the tower's front. Only with boxPosition
class GVAR(towers) {
    // defaults, no tower itself: it has no model
    class base {
        model = "";
        className = "";
        antennaHeight = 20;
        racks = 4;
        mounting = "post";
        boxPosition[] = {};
        boxDir = 0;
    };
    class TTowerBig_1: base {
        model = "ttowerbig_1_f.p3d";
        className = "Land_TTowerBig_1_F";
        antennaHeight = 40;
        racks = 6;
    };
    class TTowerBig_2: base {
        model = "ttowerbig_2_f.p3d";
        className = "Land_TTowerBig_2_F";
        antennaHeight = 48;
        racks = 6;
    };
    // the axes of these two masts as measured for the cabinets
    class TTowerSmall_1: base {
        model = "ttowersmall_1_f.p3d";
        className = "Land_TTowerSmall_1_F";
        antennaHeight = 12;
        racks = 2;
        mounting = "mast";
        boxPosition[] = {0.02, 0.185, 0};
    };
    class TTowerSmall_2: TTowerSmall_1 {
        model = "ttowersmall_2_f.p3d";
        className = "Land_TTowerSmall_2_F";
        antennaHeight = 16;
        boxPosition[] = {0.38, -0.365, 0};
    };
    class Communication: base {
        model = "communication_f.p3d";
        className = "Land_Communication_F";
        antennaHeight = 30;
    };
};
