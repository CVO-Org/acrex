// The towers the module knows. Other mods can add theirs to this list; the class names are free.
//   model              file name of the tower's model: towers of the terrain don't always have a config class
//   cabinetPosition[]  place of the cabinet's base on the platform, in the tower's model space (worldToModel), in metres.
//                      Empty: not measured yet, the module leaves this tower out
//   cabinetDir         direction the cabinet's door faces, in degrees clockwise from the tower's front
//   antennaHeight      above the tower's position, in metres
//   power, powerFactor, antenna  as on the relay objects (acrex_relay_fnc_addRelay)
// The values of cabinetPosition and cabinetDir come from the mission towermeasure.VR.
class GVAR(towers) {
    // same values as the Radio Relay (Large), which uses this model
    class TTowerBig_1 {
        model = "ttowerbig_1_f.p3d";
        cabinetPosition[] = {};
        cabinetDir = 0;
        antennaHeight = 40;
        antenna = "ACRE_643CM_VHF_TNC";
        power = 20000;
        powerFactor = 2;
    };
};
