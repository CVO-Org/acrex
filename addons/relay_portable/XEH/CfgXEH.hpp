// No need to change anything here
class Extended_PreInit_EventHandlers {
    class ADDON {
        init = QUOTE(call COMPILE_FILE(XEH\XEH_preInit));
    };
};

class Extended_PostInit_EventHandlers {
    class ADDON {
        init = QUOTE(call COMPILE_FILE(XEH\XEH_postInit));
    };
};

// deployed relay cases (all colours): become relays on the server
class Extended_InitPost_EventHandlers {
    #define CASE_INIT(colour) \
    class GVAR(DOUBLES(deployed,colour)) { \
        class ADDON { \
            init = QUOTE(_this call FUNC(initCase)); \
        }; \
    }
    CASE_INIT(sand);
    CASE_INIT(olive);
    CASE_INIT(black);
};
