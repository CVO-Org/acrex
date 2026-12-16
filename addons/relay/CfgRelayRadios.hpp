// Radios a relay can have: class name = ACRE2 radio class. Other mods can add theirs to this list.
// A relay radio that isn't listed here (setting "radio" of acrex_relay_fnc_addRelay) forwards every frequency.
class GVAR(radios) {
    class ACRE_PRC117F {
        rack = "ACRE_VRC103";   // ACRE2 rack class the radio fits in
        canRelay = 1;           // 0: a relay forwards nothing over this radio
        frequencyMin = 30;      // MHz. Not from ACRE2's acre_arsenalStats_frequency*: their units differ between radios
        frequencyMax = 512;
    };
    class ACRE_PRC152: ACRE_PRC117F {
        rack = "ACRE_VRC110";
    };
    class ACRE_PRC148: ACRE_PRC117F {
        rack = "ACRE_VRC111";
    };
    class ACRE_PRC77: ACRE_PRC117F {
        rack = "ACRE_VRC64";
        frequencyMax = 76;
    };
    class ACRE_SEM70: ACRE_PRC117F {
        rack = "ACRE_SEM90";
        frequencyMax = 80;
    };
};
