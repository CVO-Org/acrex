class CfgWeapons {
    class CBA_MiscItem;
    class CBA_MiscItem_ItemInfo;

    // the carried relay case: rack, batteries and cables in a hard case, for a larger backpack
    // mass 180: fits a Kitbag (280) or a Carryall (320), not an Assault Pack (160)
    class GVAR(item_base): CBA_MiscItem {
        scope = 1;
        scopeArsenal = 1;
        author = ECSTRING(main,author);
        descriptionShort = CSTRING(case_desc);
        model = QPATHTOEF(housings,data\relay_case.p3d);
        hiddenSelections[] = {"metal", "case"};
        class ItemInfo: CBA_MiscItem_ItemInfo {
            mass = 180;
        };
    };

    #define RELAY_CASE_ITEM(COLOUR) \
    class GVAR(DOUBLES(case,COLOUR)): GVAR(item_base) { \
        scope = 2; \
        scopeArsenal = 2; \
        displayName = CSTRING(DOUBLES(case,COLOUR)); \
        picture = QPATHTOF(data\DOUBLES(case,COLOUR)_ca.paa); \
        hiddenSelectionsTextures[] = {QPATHTOEF(housings,data\DOUBLES(metal,COLOUR)_light_co.paa), QPATHTOEF(housings,data\DOUBLES(case,COLOUR)_light_co.paa)}; \
        GVAR(deployed) = QGVAR(DOUBLES(deployed,COLOUR)); \
    }

    RELAY_CASE_ITEM(sand);
    RELAY_CASE_ITEM(olive);
    RELAY_CASE_ITEM(black);
    RELAY_CASE_ITEM(gray);

    // cases for one kind of radio, the same list as in CfgVehicles.hpp
    #define FIXED_RELAY_CASE_ITEM(COLOUR,RADIO) \
    class GVAR(TRIPLES(case,RADIO,COLOUR)): GVAR(DOUBLES(case,COLOUR)) { \
        displayName = CSTRING(TRIPLES(deployed,RADIO,COLOUR)); \
        descriptionShort = CSTRING(DOUBLES(case_desc,RADIO)); \
        GVAR(deployed) = QGVAR(TRIPLES(deployed,RADIO,COLOUR)); \
    }
    #define FIXED_RELAY_CASE_ITEMS(COLOUR) \
    FIXED_RELAY_CASE_ITEM(COLOUR,prc117f); \
    FIXED_RELAY_CASE_ITEM(COLOUR,prc152); \
    FIXED_RELAY_CASE_ITEM(COLOUR,prc148)

    FIXED_RELAY_CASE_ITEMS(olive);
};
