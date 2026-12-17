// External antennas a Radio Station Rack can be connected to: class name = class of the object. Other mods can add theirs.
class GVAR(antennas) {
    // cablePoints[] instead of cablePoint[]: memory points of the antenna's model, one socket for each rack.
    // the place of the antenna: that of the object, or what the function in its class says (acre_antennaPosFnc, as for ACRE2). An object can
    // allow another number of racks with its variable acrex_racks_maxRacks
    class vhf30108spike {
        component = "ACRE_243CM_VHF_TNC";       // ACRE2 antenna a connected radio gets
        // where the cable is plugged in, from the origin of the model in metres. ACRE2's ground spike has no memory point for it: the
        // connector on its side
        cablePoint[] = {-0.097, -0.003, 0.033};
        racks = 1;                              // this many racks can be connected at the same time
        radios[] = {};                          // radios that can use it, {} for all. The plug doesn't matter, the mod puts it on
        displayName = CSTRING(groundSpike);
        mastPair = "vhf30108Item";              // what it becomes when a player puts the mast on or takes it off
    };
    class vhf30108Item: vhf30108spike {
        component = "ACRE_643CM_VHF_TNC";
        cablePoint[] = {-0.097, -0.003, 4.126}; // the same ground spike on top of the mast
        displayName = CSTRING(groundSpikeMast);
        mastPair = "vhf30108spike";
    };
};
