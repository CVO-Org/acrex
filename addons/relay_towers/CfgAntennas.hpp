// a connector box is an external antenna for the Radio Station Racks (addon racks): it stands for the antenna of its tower
class EGVAR(racks,antennas) {
    class GVAR(box) {
        component = "ACRE_643CM_VHF_TNC";
        // one socket per rack: memory points of the model, in the order they are used
        cablePoints[] = {"connector_1", "connector_2", "connector_3", "connector_4", "connector_5", "connector_6"};
        racks = 6;          // for a box without a tower; else the tower's value (CfgTowers.hpp)
        radios[] = {};      // all
        displayName = CSTRING(tower);
        mastPair = "";
    };
};
