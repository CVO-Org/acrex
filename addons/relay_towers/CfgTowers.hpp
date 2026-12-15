// The towers the module knows. Other mods can add theirs to this list; the class names are free.
//   model              file name of the tower's model: towers of the terrain don't always have a config class
//   cabinetPosition[]  place of the cabinet's base on the platform, in the tower's model space (worldToModel), in metres.
//                      Empty: not measured yet, the module leaves this tower out
//   cabinet            the cabinet to put there: acrex_relay_towers_cabinet for a platform, acrex_relay_towers_mast_cabinet
//                      to hang on a mast, it has no post and holds one radio
//   cabinetDir         direction the cabinet's door faces, in degrees clockwise from the tower's front
//   antennaHeight      above the tower's position, in metres
//   power, powerFactor, antenna  as on the relay objects (acrex_relay_fnc_addRelay)
// The places are set by hand in the editor mission towerplace.VR, which exports these entries when it is saved.
class GVAR(towers) {
    // defaults, no tower itself: it has no model
    class base {
        model = "";
        cabinet = QGVAR(cabinet);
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
        cabinetPosition[] = {0.34, 0.66, 2.92};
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
        cabinet = QGVAR(mast_cabinet);
        cabinetPosition[] = {0.02, 0.02, -4.98};
        cabinetDir = 0;
        antennaHeight = 12;
        power = 5000;
        powerFactor = 1;
    };
    class TTowerSmall_2: TTowerSmall_1 {
        model = "ttowersmall_2_f.p3d";
        cabinetPosition[] = {0.38, -0.53, -8.48};
        antennaHeight = 16;
    };
    class Communication: base {
        model = "communication_f.p3d";
        cabinetPosition[] = {0.02, 0.67, -16.29};
        cabinetDir = 1;
        antennaHeight = 30;
    };

    class Airport_Tower: base {
        model = "airport_tower_f.p3d";
        cabinetPosition[] = {-0.3, 1.71, 1.53};
        cabinetDir = 0;
        antennaHeight = 18;
    };
    class Airport_01_controlTower: base {
        model = "airport_01_controltower_f.p3d";
        cabinetPosition[] = {-2.15, 2.79, 7.71};
        cabinetDir = 90;
        antennaHeight = 24;
    };
    class ControlTower_02: base {
        model = "controltower_02_f.p3d";
        cabinetPosition[] = {1.59, 0.26, 2.74};
        cabinetDir = 90;
        antennaHeight = 19;
    };
    class LightHouse: base {
        model = "lighthouse_f.p3d";
        cabinetPosition[] = {0.34, -1.18, 8.13};
        cabinetDir = 225;
        antennaHeight = 26;
    };
    class Lighthouse_03_green: base {
        model = "lighthouse_03_green_f.p3d";
        cabinetPosition[] = {-0.02, -1.98, 2.42};
        cabinetDir = 0;
        antennaHeight = 16;
    };
    class Lighthouse_03_red: base {
        model = "lighthouse_03_red_f.p3d";
        cabinetPosition[] = {-0.02, -1.98, 2.42};
        cabinetDir = 0;
        antennaHeight = 16;
    };
    class ReservoirTower: base {
        model = "reservoirtower_f.p3d";
        cabinetPosition[] = {0.82, -1.5, -1.8};   // 6 cm above its collision surface, the floor you see lies higher
        cabinetDir = 135;
        antennaHeight = 14;
    };
    class SM_01_reservoirTower: base {
        model = "sm_01_reservoirtower_f.p3d";
        cabinetPosition[] = {0.82, -1.5, -1.96};   // 6 cm above its collision surface, the floor you see lies higher
        cabinetDir = 135;
        antennaHeight = 14;
    };
    class spp_Tower: base {
        model = "spp_tower_f.p3d";
        cabinetPosition[] = {-4.09, -1.51, 23.8};
        cabinetDir = 315;
        antennaHeight = 54;
    };
    class Sawmill_01_illuminati_tower: base {
        model = "sawmill_01_illuminati_tower_f.p3d";
        cabinetPosition[] = {-1.54, 1.21, 10.31};
        cabinetDir = 90;
        antennaHeight = 26;
    };
    class Crane: base {
        model = "crane_f.p3d";
        cabinetPosition[] = {-10.04, -1.48, 5.74};
        cabinetDir = 0;
        antennaHeight = 30;
    };
    class SCF_01_chimney: base {
        model = "scf_01_chimney_f.p3d";
        cabinetPosition[] = {0.71, -0.61, 24.3};
        cabinetDir = 90;
        antennaHeight = 61;
    };
    class Smokestack_01: base {
        model = "smokestack_01_f.p3d";
        cabinetPosition[] = {-3.61, 2.59, 10.75};
        cabinetDir = 135;
        antennaHeight = 46;
    };
    class Smokestack_01_factory: base {
        model = "smokestack_01_factory_f.p3d";
        cabinetPosition[] = {-3.61, 2.59, 10.75};
        cabinetDir = 135;
        antennaHeight = 46;
    };
    class Smokestack_02: base {
        model = "smokestack_02_f.p3d";
        cabinetPosition[] = {-1.51, -0.12, 19.03};
        cabinetDir = 45;
        antennaHeight = 49;
    };
};
