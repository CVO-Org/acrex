// External antennas a Radio Station Rack can be connected to: class name = class of the object. Other mods can add theirs.
class GVAR(antennas) {
    class vhf30108spike {
        component = "ACRE_243CM_VHF_TNC";       // ACRE2 antenna a connected radio gets
        // where the cable is plugged in, from the origin of the model in metres. ACRE2's ground spike has no memory point for it: the
        // connector on its side
        cablePoint[] = {-0.097, -0.003, 0.033};
        racks = 1;                              // this many racks can be connected at the same time
        radios[] = {"ACRE_PRC117F", "ACRE_PRC152", "ACRE_PRC148"};  // radios that can use it, {} for all
        mastPair = "vhf30108Item";              // what it becomes when a player puts the mast on or takes it off
    };
    class vhf30108Item: vhf30108spike {
        component = "ACRE_643CM_VHF_TNC";
        cablePoint[] = {-0.097, -0.003, 4.126}; // the same ground spike on top of the mast
        mastPair = "vhf30108spike";
    };
};
