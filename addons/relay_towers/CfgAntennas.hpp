// a connector box is an external antenna for the Radio Station Racks (addon racks): it stands for the antenna of its tower
class EGVAR(racks,antennas) {
    class GVAR(box) {
        component = "ACRE_643CM_VHF_TNC";
        cablePoint[] = {0, 0, 0.3};
        racks = 5;          // for a box without a tower; else the tower's value (CfgTowers.hpp)
        radios[] = {};      // all
        displayName = CSTRING(tower);
        mastPair = "";
    };
};
