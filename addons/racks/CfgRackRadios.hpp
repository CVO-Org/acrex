// Radios a Radio Station Rack takes: class name = ACRE2 radio class. Other mods can add theirs to this list.
class GVAR(radios) {
    class ACRE_PRC117F {
        rack = "ACRE_VRC103";       // ACRE2 rack class the radio fits in
        rackConnector = 3;          // the rack's connector for the radio, as in ACRE2's own function (sys_rack ...MountRadio)
        radioConnector = 2;         // and the radio's connector for the rack
        hasChannels = 1;            // 0: tuned with knobs, it has no channel to start on
        groundSpike = 1;            // it has the plug of ACRE2's ground spike antenna (TNC)
    };
    class ACRE_PRC152: ACRE_PRC117F {
        rack = "ACRE_VRC110";
        rackConnector = 4;
    };
    class ACRE_PRC148: ACRE_PRC152 {
        rack = "ACRE_VRC111";
    };
    class ACRE_PRC77: ACRE_PRC152 {
        rack = "ACRE_VRC64";
        hasChannels = 0;
        groundSpike = 0;
    };
    class ACRE_SEM70: ACRE_PRC152 {
        rack = "ACRE_SEM90";
        groundSpike = 0;
    };
};
