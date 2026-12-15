#define LAMP_OFF_TEXTURE "#(argb,8,8,3)color(0.06,0.09,0.03,1,CO)"

#define METAL_LOOK {"metal", QPATHTOF(data\metal_%1_%2_co.paa), QPATHTOF(data\metal_%1.rvmat)}
#define CASE_LOOK {"case", QPATHTOF(data\case_%1_%2_co.paa), QPATHTOF(data\case_%1.rvmat)}

#define CABINET_LOOK {"cabinet", QPATHTOF(data\cabinet_%1_%2_co.paa), QPATHTOF(data\cabinet_%1.rvmat)}

// the mounts of a slot: the empty one shows, the others are hidden until a radio is put in
#define MOUNT_SOURCE(SLOT,KIND,PHASE) class DOUBLES(DOUBLES(mount,SLOT),KIND) { source = "user"; animPeriod = 0; initPhase = PHASE; }
#define MOUNT_SOURCES(SLOT) \
    MOUNT_SOURCE(SLOT,empty,0); \
    MOUNT_SOURCE(SLOT,prc77,1); \
    MOUNT_SOURCE(SLOT,prc117f,1); \
    MOUNT_SOURCE(SLOT,sem70,1); \
    MOUNT_SOURCE(SLOT,prc152,1); \
    MOUNT_SOURCE(SLOT,prc148,1)

// 3DEN: colour and wear, each leaves the other as it is
#define LOOK_ATTRIBUTES \
    class GVAR(colour) { \
        displayName = CSTRING(colour); \
        tooltip = CSTRING(colour_desc); \
        property = QGVAR(colour); \
        control = "Combo"; \
        typeName = "STRING"; \
        defaultValue = QUOTE(getArray (configOf _this >> QQGVAR(defaultLook)) select 0); \
        expression = QUOTE([ARR_2(_this,_value)] call FUNC(setLook)); \
        class Values { \
            class gray  { name = CSTRING(colour_gray);  value = "gray"; }; \
            class olive { name = CSTRING(colour_olive); value = "olive"; }; \
            class black { name = CSTRING(colour_black); value = "black"; }; \
            class sand  { name = CSTRING(colour_sand);  value = "sand"; }; \
        }; \
    }; \
    class GVAR(wear) { \
        displayName = CSTRING(wear); \
        tooltip = CSTRING(wear_desc); \
        property = QGVAR(wear); \
        control = "Combo"; \
        typeName = "STRING"; \
        defaultValue = QUOTE(getArray (configOf _this >> QQGVAR(defaultLook)) select 1); \
        expression = QUOTE([ARR_3(_this,'',_value)] call FUNC(setLook)); \
        class Values { \
            class new       { name = CSTRING(wear_new);       value = "new"; }; \
            class light     { name = CSTRING(wear_light);     value = "light"; }; \
            class weathered { name = CSTRING(wear_weathered); value = "weathered"; }; \
        }; \
    }

// 3DEN: the radio in a slot
#define RADIO_ATTRIBUTE(SLOT) \
    class GVAR(DOUBLES(radio,SLOT)) { \
        displayName = CSTRING(DOUBLES(radio,SLOT)); \
        tooltip = CSTRING(radio_desc); \
        property = QGVAR(DOUBLES(radio,SLOT)); \
        control = "Combo"; \
        typeName = "STRING"; \
        defaultValue = "''"; \
        expression = QUOTE([ARR_3(_this,SLOT,_value)] call FUNC(setRadio)); \
        class Values { \
            class noRadio { name = CSTRING(radio_none); value = ""; }; \
            class prc77   { name = "AN/PRC-77";   value = "prc77"; }; \
            class prc117f { name = "AN/PRC-117F"; value = "prc117f"; }; \
            class sem70   { name = "SEM 70";      value = "sem70"; }; \
            class prc152  { name = "AN/PRC-152";  value = "prc152"; }; \
            class prc148  { name = "AN/PRC-148";  value = "prc148"; }; \
        }; \
    }

// 3DEN: a checkbox that sets an animation source to 1 (lid or door open, post hidden)
#define CHECK_ATTRIBUTE(NAME,SOURCE) \
    class GVAR(NAME) { \
        displayName = CSTRING(NAME); \
        tooltip = CSTRING(DOUBLES(NAME,desc)); \
        property = QGVAR(NAME); \
        control = "Checkbox"; \
        typeName = "BOOL"; \
        defaultValue = "false"; \
        expression = QUOTE(_this animateSource [ARR_3('SOURCE',parseNumber _value,true)]); \
    }
