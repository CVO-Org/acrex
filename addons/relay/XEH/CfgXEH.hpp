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

// relay objects: through CBA instead of class EventHandlers in CfgVehicles, which would replace the inherited
// event handlers of the vanilla classes (and CBA's own)
class Extended_InitPost_EventHandlers {
    class GVAR(medium) {
        class ADDON {
            init = QUOTE(_this call FUNC(initRelayObject));
        };
    };
    class GVAR(large) {
        class ADDON {
            init = QUOTE(_this call FUNC(initRelayObject));
        };
    };
};
