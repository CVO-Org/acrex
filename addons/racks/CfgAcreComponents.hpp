// ACRE2's racks raise the power of their radio (to 20 or 50 W). A Radio Station Rack doesn't: acrex_racks_fnc_handleMount
// only connects the radio there, and calls ACRE2's own function for every other object, e.g. a vehicle
#define QUIET_RACK(rack) \
    class rack: ACRE_BaseRack { \
        class Interfaces { \
            class CfgAcreDataInterface { \
                mountRadio = QFUNC(handleMount); \
                unmountRadio = QFUNC(handleUnmount); \
            }; \
        }; \
    }

class CfgAcreComponents {
    class ACRE_BaseRack;
    QUIET_RACK(ACRE_VRC64);
    QUIET_RACK(ACRE_VRC103);
    QUIET_RACK(ACRE_VRC110);
    QUIET_RACK(ACRE_VRC111);
    QUIET_RACK(ACRE_SEM90);
};
