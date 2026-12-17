// submenu "Checks" for the ACE main actions of every housing that is a Radio Station Rack, also with a closed lid
#define CHECK_ACTION(NAME,KIND,TITLE) \
    class DOUBLES(acrex_relay_check,NAME) { \
        displayName = QUOTE($STR_acrex_relay_##TITLE); \
        condition = QUOTE([ARR_2(_player,QQUOTE(KIND))] call acrex_relay_fnc_canCheck); \
        statement = QUOTE([ARR_2(_target,QQUOTE(NAME))] call acrex_relay_fnc_checkStation); \
        exceptions[] = {"isNotInside", "isNotSitting"}; \
        icon = "\a3\ui_f\data\igui\cfg\simpletasks\types\radio_ca.paa"; \
    }
#define CHECK_ACTIONS \
    class acrex_relay_checks { \
        displayName = "$STR_acrex_relay_checks"; \
        condition = QUOTE(alive _target && { ([ARR_2(_player,QQUOTE(hardware))] call acrex_relay_fnc_canCheck) || { [ARR_2(_player,QQUOTE(network))] call acrex_relay_fnc_canCheck } }); \
        statement = ""; \
        icon = "\a3\ui_f\data\igui\cfg\simpletasks\types\radio_ca.paa"; \
        CHECK_ACTION(hardware,hardware,checkHardware); \
        CHECK_ACTION(direct,network,checkDirect); \
        CHECK_ACTION(chained,network,checkChained); \
    }
