// 3DEN attributes of housings that are Radio Station Racks by their config, read by acrex_racks_fnc_initHousing

// radio, channel and mode of a slot, counted from 1
#define RACK_SLOT_ATTRIBUTES(SLOT) \
    RACK_RADIO_ATTRIBUTES(SLOT,attr_radio,attr_channel); \
    RACK_MODE_ATTRIBUTE(SLOT)
// without the mode, for housings that only have one. RADIO_TITLE, CHANNEL_TITLE: stringtable keys
#define RACK_RADIO_ATTRIBUTES(SLOT,RADIO_TITLE,CHANNEL_TITLE) \
    class EGVAR(racks,start_radio##SLOT) { \
        displayName = ECSTRING(racks,RADIO_TITLE); \
        tooltip = ECSTRING(racks,attr_radio_desc); \
        property = QEGVAR(racks,start_radio##SLOT); \
        control = "Combo"; \
        typeName = "STRING"; \
        defaultValue = "''"; \
        expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(racks,start_radio##SLOT),_value)]; [_this] call EFUNC(racks,show3DEN)); \
        class Values { \
            class none   { name = ECSTRING(racks,attr_radio_none); value = ""; }; \
            class prc117 { name = "AN/PRC-117F"; value = "ACRE_PRC117F"; }; \
            class prc152 { name = "AN/PRC-152"; value = "ACRE_PRC152"; }; \
            class prc148 { name = "AN/PRC-148"; value = "ACRE_PRC148"; }; \
            class prc77  { name = "AN/PRC-77"; value = "ACRE_PRC77"; }; \
            class sem70  { name = "SEM 70"; value = "ACRE_SEM70"; }; \
        }; \
    }; \
    class EGVAR(racks,start_channel##SLOT) { \
        displayName = ECSTRING(racks,CHANNEL_TITLE); \
        tooltip = ECSTRING(racks,attr_channel_desc); \
        property = QEGVAR(racks,start_channel##SLOT); \
        control = "EditShort"; \
        typeName = "NUMBER"; \
        validate = "number"; \
        defaultValue = "1"; \
        expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(racks,start_channel##SLOT),_value)]); \
    }
#define RACK_MODE_ATTRIBUTE(SLOT) \
    class EGVAR(racks,start_mode##SLOT) { \
        displayName = ECSTRING(racks,attr_mode); \
        tooltip = ECSTRING(racks,attr_mode_desc); \
        property = QEGVAR(racks,start_mode##SLOT); \
        control = "Combo"; \
        typeName = "STRING"; \
        defaultValue = "'operator'"; \
        expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(racks,start_mode##SLOT),_value)]); \
        class Values { \
            class operator { name = ECSTRING(racks,mode_operator); value = "operator"; }; \
            class relay    { name = ECSTRING(racks,mode_relay); value = "relay"; }; \
        }; \
    }

// the built-in speaker of a slot, for housings that have one (acrex_racks_speaker)
#define RACK_VOLUME(STEP,VALUE) class step##STEP { name = QUOTE(STEP %); value = VALUE; }
#define RACK_SPEAKER_ATTRIBUTES(SLOT) \
    class EGVAR(racks,start_speaker##SLOT) { \
        displayName = ECSTRING(racks,attr_speaker); \
        tooltip = ECSTRING(racks,attr_speaker_desc); \
        property = QEGVAR(racks,start_speaker##SLOT); \
        control = "Checkbox"; \
        typeName = "BOOL"; \
        defaultValue = "false"; \
        expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(racks,start_speaker##SLOT),_value)]); \
    }; \
    class EGVAR(racks,start_volume##SLOT) { \
        displayName = ECSTRING(racks,attr_volume); \
        property = QEGVAR(racks,start_volume##SLOT); \
        control = "Combo"; \
        typeName = "NUMBER"; \
        defaultValue = "0.6"; \
        expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(racks,start_volume##SLOT),_value)]); \
        class Values { \
            RACK_VOLUME(20,0.2); \
            RACK_VOLUME(40,0.4); \
            RACK_VOLUME(60,0.6); \
            RACK_VOLUME(80,0.8); \
            RACK_VOLUME(100,1); \
        }; \
    }

// which kinds of radios the housing takes, one checkbox each (acrex_racks_fnc_getStartAllowed). RADIO: ACRE2 class
#define RACK_ALLOW_ATTRIBUTE(RADIO) \
    class EGVAR(racks,start_allow_##RADIO) { \
        displayName = ECSTRING(racks,attr_allow_##RADIO); \
        tooltip = ECSTRING(racks,attr_allow_desc); \
        property = QEGVAR(racks,start_allow_##RADIO); \
        control = "Checkbox"; \
        typeName = "BOOL"; \
        defaultValue = "true"; \
        expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(racks,start_allow_##RADIO),_value)]); \
    }
#define RACK_ALLOW_ATTRIBUTES \
    RACK_ALLOW_ATTRIBUTE(ACRE_PRC117F); \
    RACK_ALLOW_ATTRIBUTE(ACRE_PRC152); \
    RACK_ALLOW_ATTRIBUTE(ACRE_PRC148); \
    RACK_ALLOW_ATTRIBUTE(ACRE_PRC77); \
    RACK_ALLOW_ATTRIBUTE(ACRE_SEM70)

// the whole rack
#define RACK_ATTRIBUTES \
    class EGVAR(racks,start_name) { \
        displayName = ECSTRING(racks,name); \
        tooltip = ECSTRING(racks,attr_name_desc); \
        property = QEGVAR(racks,start_name); \
        control = "Edit"; \
        typeName = "STRING"; \
        defaultValue = "''"; \
        expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(racks,start_name),_value)]); \
    }; \
    class EGVAR(racks,start_connect) { \
        displayName = ECSTRING(racks,attr_connect); \
        tooltip = ECSTRING(racks,attr_connect_desc); \
        property = QEGVAR(racks,start_connect); \
        control = "Checkbox"; \
        typeName = "BOOL"; \
        defaultValue = "false"; \
        expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(racks,start_connect),_value)]); \
    }; \
    class EGVAR(racks,start_preset) { \
        displayName = ECSTRING(racks,attr_preset); \
        tooltip = ECSTRING(racks,attr_preset_desc); \
        property = QEGVAR(racks,start_preset); \
        control = "Combo"; \
        typeName = "STRING"; \
        defaultValue = "''"; \
        expression = QUOTE(_this setVariable [ARR_2(QQEGVAR(racks,start_preset),_value)]); \
        class Values { \
            class none     { name = ECSTRING(racks,attr_preset_none); value = ""; }; \
            class default1 { name = "default";  value = "default"; }; \
            class default2 { name = "default2"; value = "default2"; }; \
            class default3 { name = "default3"; value = "default3"; }; \
            class default4 { name = "default4"; value = "default4"; }; \
        }; \
    }

// ACE main actions of such a housing: its slots, the external antenna
#define RACK_ACTIONS \
    class acre_sys_rack_racks { \
        displayName = "$STR_ACRE_sys_rack_Racks"; \
        condition = "alive _target"; \
        statement = ""; \
        insertChildren = QUOTE([ARR_2(_target,_player)] call EFUNC(racks,rackActions)); \
        icon = "\idi\acre\addons\ace_interact\data\icons\rack3.paa"; \
    }; \
    class EGVAR(racks,connect) { \
        displayName = ECSTRING(racks,connect); \
        condition = QUOTE([_target] call EFUNC(racks,canConnect)); \
        statement = QUOTE([_target] call EFUNC(racks,connect)); \
        insertChildren = QUOTE([_target] call EFUNC(racks,connectChildren)); \
        icon = "\idi\acre\addons\ace_interact\data\icons\connect.paa"; \
    }; \
    class EGVAR(racks,disconnect) { \
        displayName = ECSTRING(racks,disconnect); \
        condition = QUOTE(!isNull ([_target] call EFUNC(racks,getExternalAntenna))); \
        statement = QUOTE([_target] call EFUNC(racks,disconnect)); \
        icon = "\idi\acre\addons\ace_interact\data\icons\disconnect.paa"; \
    }
