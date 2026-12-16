class CfgVehicles {
    // ACRE2's action to connect a player's own radio isn't offered for a ground spike that a rack is connected to: without a radio in the
    // rack ACRE2 would take it for free. The rest of the conditions as in ACRE2 (sys_gsa CfgVehicles.hpp, 2.14)
    class House;
    class vhf30108Item: House {
        class ACE_Actions {
            class ACE_MainActions {
                class ACRE_connect {
                    condition = QUOTE(!([ARR_2(_player,_target)] call acre_sys_gsa_fnc_isAntennaConnected) && {!([_target] call FUNC(hasRacks))} && {[ARR_2(_player,_target)] call acre_sys_gsa_fnc_hasCompatibleRadios});
                };
            };
        };
    };
    class vhf30108spike: House {
        class ACE_Actions {
            class ACE_MainActions {
                class ACRE_connect {
                    condition = QUOTE(!([ARR_2(_player,_target)] call acre_sys_gsa_fnc_isAntennaConnected) && {!([_target] call FUNC(hasRacks))});
                };
            };
        };
    };
};
