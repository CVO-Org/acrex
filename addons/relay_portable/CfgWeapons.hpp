class CfgWeapons {
    class CBA_MiscItem;
    class CBA_MiscItem_ItemInfo;

    // the carried relay case: rack, batteries and cables in a hard case, for a larger backpack
    // mass 180: fits a Kitbag (280) or a Carryall (320), not an Assault Pack (160)
    #define RELAY_CASE_ITEM(colour,preview) \
    class GVAR(DOUBLES(case,colour)): CBA_MiscItem { \
        scope = 2; \
        scopeArsenal = 2; \
        author = ECSTRING(main,author); \
        displayName = CSTRING(DOUBLES(case,colour)); \
        descriptionShort = CSTRING(case_desc); \
        picture = preview; \
        model = "\A3\Structures_F_Heli\Items\Luggage\PlasticCase_01_medium_F.p3d"; \
        GVAR(deployed) = QGVAR(DOUBLES(deployed,colour)); \
        class ItemInfo: CBA_MiscItem_ItemInfo { \
            mass = 180; \
        }; \
    }

    RELAY_CASE_ITEM(sand,"\A3\EditorPreviews_F\Data\CfgVehicles\Land_PlasticCase_01_medium_F.jpg");
    RELAY_CASE_ITEM(olive,"\A3\EditorPreviews_F_Enoch\Data\CfgVehicles\Land_PlasticCase_01_medium_olive_F.jpg");
    RELAY_CASE_ITEM(black,"\A3\EditorPreviews_F_Enoch\Data\CfgVehicles\Land_PlasticCase_01_medium_black_F.jpg");
};
