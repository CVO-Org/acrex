// stations become Radio Station Racks on the server
class Extended_InitPost_EventHandlers {
    class GVAR(desk_station) {
        class ADDON {
            init = QUOTE(_this call EFUNC(racks,initHousing));
        };
    };
};
