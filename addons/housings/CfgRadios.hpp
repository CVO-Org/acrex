// The radios a slot can show, by the name of their mount in the housings' models. The radio is no part of the housing:
// acrex_housings_fnc_setRadio places the in-game radio's own model in the slot, or a placeholder.
//   item         CfgWeapons class, its model is used...
//   useItemModel ...when this is 1. 0: placeholder - the PRC-117F has no model in ACRE2, and the handhelds' models have
//                a fixed 30-50 cm antenna that would stick out through the side of the housing
//   front, up    where the item model's front and top point, in its own axes [right, forward, up]
//   panel        the middle of its front, in the same axes: this point goes onto the slot's
// Sizes of ACRE2's models measured in 2.14.0.
class GVAR(radios) {
    class prc77 {
        item = "ACRE_PRC77";
        useItemModel = 1;
        placeholder = QPATHTOF(data\radio_prc77.p3d);
        front[] = {0, 0, 1};
        up[] = {0, 1, 0};
        panel[] = {0, 0, 0.118};
    };
    class prc117f {
        item = "ACRE_PRC117F";
        useItemModel = 0;
        placeholder = QPATHTOF(data\radio_prc117f.p3d);
        front[] = {0, 1, 0};
        up[] = {0, 0, 1};
        panel[] = {0, 0, 0};
    };
    class sem70 {
        item = "ACRE_SEM70";
        useItemModel = 1;
        placeholder = QPATHTOF(data\radio_sem70.p3d);
        front[] = {0, 0, 1};
        up[] = {0, 1, 0};
        panel[] = {0, 0, 0.135};
    };
    class prc152 {
        item = "ACRE_PRC152";
        useItemModel = 0;
        placeholder = QPATHTOF(data\radio_prc152.p3d);
        front[] = {0, 1, 0};
        up[] = {0, 0, 1};
        panel[] = {-0.007, 0.019, -0.265};
    };
    class prc148 {
        item = "ACRE_PRC148";
        useItemModel = 0;
        placeholder = QPATHTOF(data\radio_prc148.p3d);
        front[] = {0, 1, 0};
        up[] = {0, 0, 1};
        panel[] = {0, 0.017, -0.237};
    };
};
