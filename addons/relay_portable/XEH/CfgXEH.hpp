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

// deployed relay cases (all of them inherit from this one): become relays on the server
class Extended_InitPost_EventHandlers {
    class GVAR(base) {
        class ADDON {
            init = QUOTE(_this call FUNC(initCase));
        };
    };
};
