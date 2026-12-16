class RscText;
class RscEdit;
class RscButtonMenuOK;
class RscButtonMenuCancel;

// the station name (acrex_racks_fnc_rename)
class GVAR(rename) {
    idd = -1;
    movingEnable = 1;
    onLoad = QUOTE(uiNamespace setVariable [ARR_2(QQGVAR(renameDisplay),_this select 0)]);
    class ControlsBackground {
        class title: RscText {
            idc = -1;
            text = CSTRING(name);
            x = 0.3;
            y = 0.42;
            w = 0.4;
            h = 0.045;
            colorBackground[] = {"(profileNamespace getVariable ['GUI_BCG_RGB_R',0.13])", "(profileNamespace getVariable ['GUI_BCG_RGB_G',0.54])", "(profileNamespace getVariable ['GUI_BCG_RGB_B',0.21])", 1};
        };
        class background: title {
            text = "";
            y = 0.47;
            h = 0.075;
            colorBackground[] = {0, 0, 0, 0.7};
        };
    };
    class Controls {
        class edit: RscEdit {
            idc = IDC_NAME;
            maxChars = MAX_NAME;
            tooltip = CSTRING(name_desc);
            x = 0.31;
            y = 0.485;
            w = 0.38;
            h = 0.045;
        };
        class ok: RscButtonMenuOK {
            x = 0.58;
            y = 0.55;
            w = 0.12;
            h = 0.045;
        };
        class cancel: RscButtonMenuCancel {
            x = 0.3;
            y = 0.55;
            w = 0.12;
            h = 0.045;
        };
    };
};
