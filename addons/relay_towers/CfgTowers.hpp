// The towers the module knows. Other mods can add theirs to this list; the class names are free.
//   model              file name of the tower's model: towers of the terrain don't always have a config class
//   cabinetPosition[]  place of the cabinet's base on the platform, in the tower's model space (worldToModel), in metres.
//                      Empty: not measured yet, the module leaves this tower out
//   racks              size of the cabinet: 1 to 5 racks
//   mounting           "ground" (own feet), "post" (own post, 0.85 m higher), "mast" (bracket for the tower's mast) or "none"
//   cabinetDir         direction the cabinet's door faces, in degrees clockwise from the tower's front
//   antennaHeight      above the tower's position, in metres
//   power, powerFactor, antenna  as on the relay objects (acrex_relay_fnc_addRelay)
// The places are set by hand in the editor mission towerplace.VR, which exports these entries when it is saved.
class GVAR(towers) {
    // defaults, no tower itself: it has no model
    class base {
        model = "";
        racks = 3;
        mounting = "ground";
        cabinetPosition[] = {};
        cabinetDir = 0;
        antennaHeight = 20;
        antenna = "ACRE_643CM_VHF_TNC";
        power = 20000;
        powerFactor = 2;
    };

    // radio towers. Height of TTowerBig_1 as on the Radio Relay (Large), values of TTowerSmall_1 as on the Radio Relay
    // (Medium): they use these models
    class TTowerBig_1: base {
        model = "ttowerbig_1_f.p3d";
        mounting = "mast";
        cabinetPosition[] = {0.28, 0.61, 3.43};
        cabinetDir = 0;
        antennaHeight = 40;
    };
    class TTowerBig_2: base {
        model = "ttowerbig_2_f.p3d";
        cabinetPosition[] = {0.4, 0.12, 0.78};
        cabinetDir = 90;
        antennaHeight = 48;
    };
    class TTowerSmall_1: base {
        model = "ttowersmall_1_f.p3d";
        racks = 1;
        mounting = "mast";
        cabinetPosition[] = {0.02, 0.32, -4.13};
        cabinetDir = 0;
        antennaHeight = 12;
        power = 5000;
        powerFactor = 1;
    };
    class TTowerSmall_2: TTowerSmall_1 {
        model = "ttowersmall_2_f.p3d";
        cabinetPosition[] = {0.38, -0.23, -7.63};
        antennaHeight = 16;
    };
    class Communication: base {
        model = "communication_f.p3d";
        cabinetPosition[] = {0.02, 0.67, -16.29};
        cabinetDir = 1;
        antennaHeight = 30;
    };
};
