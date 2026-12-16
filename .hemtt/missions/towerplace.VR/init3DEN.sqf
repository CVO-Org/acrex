// Tower placing: the towers are set up in the editor, each with a relay cabinet in its own layer.
//   1. Move and turn the cabinets to where they should stand.
//   2. Save the mission: every save writes the entries for addons\relay_towers\CfgTowers.hpp to the clipboard and the RPT
//      ("[acrex][towerplace] ..."). cabinetDir and cabinetPosition follow the tower, so it may be moved and turned too.
// Another tower: place it and a Radio Cabinet on it, with the racks and the mounting that suit it.
// A cabinet belongs to the nearest building. A tower whose cabinet is deleted is left out.
// The towers are only set up while the mission has no cabinet, so saved work stays.

#define CABINET "acrex_housings_cabinet"
// metres between the towers, towers per row, farthest tower a cabinet can belong to
#define SPACING 60
#define COLUMNS 5
#define MAX_DISTANCE 30
// the antenna above the platform, for towers that have no entry yet
#define ANTENNA 6
#define TOWERS [ \
    "Land_TTowerBig_1_F", "Land_TTowerBig_2_F", "Land_TTowerSmall_1_F", "Land_TTowerSmall_2_F", "Land_Communication_F", \
    "Land_Airport_Tower_F", "Land_Airport_01_controlTower_F", "Land_ControlTower_02_F", "Land_LightHouse_F", \
    "Land_Lighthouse_03_red_F", "Land_Lighthouse_03_green_F", "Land_ReservoirTower_F", "Land_SM_01_reservoirTower_F", \
    "Land_WaterTower_01_F", "Land_spp_Tower_F", "Land_Sawmill_01_illuminati_tower_F", "Land_Crane_F", \
    "Land_SCF_01_chimney_F", "Land_Smokestack_01_F", "Land_Smokestack_01_factory_F", "Land_Smokestack_02_F", \
    "Land_Smokestack_03_F", "Land_Radar_F" \
]

// in uiNamespace: the event handler stays for the whole editor session, missionNamespace doesn't
uiNamespace setVariable ["towerplace_fnc_log", {
    diag_log text ("[acrex][towerplace] " + (_this joinString "|"));
}];

// a tower's entry in CfgTowers.hpp, configNull without one
uiNamespace setVariable ["towerplace_fnc_entry", {
    params ["_tower"];
    private _model = toLowerANSI (getModelInfo _tower select 0);
    private _entries = "getText (_x >> 'model') != ''" configClasses (configFile >> "acrex_relay_towers_towers");
    private _index = _entries findIf { toLowerANSI getText (_x >> "model") == _model };
    if (_index < 0) exitWith { configNull };
    _entries select _index
}];

uiNamespace setVariable ["towerplace_fnc_export", {
    private _log = uiNamespace getVariable "towerplace_fnc_log";
    private _objects = all3DENEntities select 0;
    private _cabinets = _objects select { typeOf _x == CABINET };
    private _towers = _objects select { _x isKindOf "Building" && { typeOf _x != CABINET } };
    private _text = [];
    private _models = [];
    private _problems = [];
    {
        private _cabinet = _x;
        private _near = [_towers, [], { _x distance2D _cabinet }, "ASCEND"] call BIS_fnc_sortBy;
        if (_near isEqualTo [] || { (_near select 0) distance2D _cabinet > MAX_DISTANCE }) then {
            _problems pushBack format ["no tower near the cabinet at %1", mapGridPosition _cabinet];
            continue
        };
        private _tower = _near select 0;
        private _model = toLowerANSI (getModelInfo _tower select 0);
        if (_model in _models) then {
            _problems pushBack format ["more than one cabinet for %1", typeOf _tower];
            continue
        };
        _models pushBack _model;

        private _position = _tower worldToModel ASLToAGL getPosASL _cabinet;
        private _fwd = _tower vectorWorldToModel vectorDir _cabinet;
        private _dir = round ((_fwd select 0) atan2 (_fwd select 1));
        _dir = (_dir + 360) mod 360;
        private _height = (getPosASL _cabinet select 2) - (getPosASL _tower select 2);

        private _entry = [_tower] call (uiNamespace getVariable "towerplace_fnc_entry");
        private _name = configName _entry;
        private _antennaHeight = getNumber (_entry >> "antennaHeight");
        if (isNull _entry) then {
            _name = typeOf _tower;
            if (_name select [0, 5] == "Land_") then { _name = _name select [5] };
            if (_name select [count _name - 2] == "_F") then { _name = _name select [0, count _name - 2] };
            _antennaHeight = round (_height + ANTENNA);
        };

        private _racks = (_cabinet get3DENAttribute "acrex_housings_racks") param [0, 3];
        private _mounting = (_cabinet get3DENAttribute "acrex_housings_mounting") param [0, "ground"];

        _text append [
            format ["    class %1: base {", _name],
            format ["        model = ""%1"";", _model],
            format ["        racks = %1;", _racks],
            format ["        mounting = ""%1"";", _mounting],
            format ["        cabinetPosition[] = {%1};", (_position apply { _x toFixed 2 }) joinString ", "],
            format ["        cabinetDir = %1;", _dir],
            format ["        antennaHeight = %1;", _antennaHeight],
            "    };"
        ];
        ["place", typeOf _tower, _model, (_position apply { _x toFixed 3 }) joinString ",", str _dir, _height toFixed 2, str _racks, _mounting] call _log;
    } forEach _cabinets;

    { [_x] call _log } forEach _text;
    { ["problem", _x] call _log } forEach _problems;
    ["exported", str count _models, str count _problems] call _log;
    copyToClipboard (_text joinString toString [13, 10]);
    if (_problems isEqualTo []) then {
        [format ["%1 towers copied to the clipboard", count _models], 0, 4] call BIS_fnc_3DENNotification;
    } else {
        [format ["%1 towers copied to the clipboard, but: %2", count _models, _problems joinString ", "], 1, 8] call BIS_fnc_3DENNotification;
    };
}];

if !( uiNamespace getVariable ["towerplace_started", false] ) then {
    uiNamespace setVariable ["towerplace_started", true];
    add3DENEventHandler ["OnMissionSave", {
        // another mission may be opened in the same session
        if (all3DENEntities select 0 findIf { typeOf _x == CABINET } == -1) exitWith {};
        call (uiNamespace getVariable "towerplace_fnc_export");
    }];
};

[] spawn {
    waitUntil { !isNull findDisplay 313 };
    uiSleep 3;
    if !( is3DEN ) exitWith {};
    private _log = uiNamespace getVariable "towerplace_fnc_log";
    private _objects = all3DENEntities select 0;
    private _cabinets = _objects select { typeOf _x == CABINET };
    if (_cabinets isNotEqualTo []) exitWith {
        {
            private _cabinet = _x;
            private _tower = ([_objects select { _x isKindOf "Building" && { typeOf _x != CABINET } }, [], { _x distance2D _cabinet }, "ASCEND"] call BIS_fnc_sortBy) param [0, objNull];
            private _spot = _tower worldToModel ASLToAGL getPosASL _cabinet;
            private _entry = [_tower] call (uiNamespace getVariable "towerplace_fnc_entry");
            private _listed = getArray (_entry >> "cabinetPosition");
            private _off = if (_listed isEqualTo []) then { "x" } else { (_spot distance _listed) toFixed 2 };
            private _racks = _cabinet getVariable ["acrex_housings_racks", -1];
            private _mounting = _cabinet getVariable ["acrex_housings_mounting", "?"];
            ["saved", typeOf _tower, (_spot apply { _x toFixed 2 }) joinString ",", "off list " + _off, str _racks, _mounting] call _log;
        } forEach _cabinets;
        ["ready", "saved towers kept"] call _log;
    };

    private _player = _objects select 0;
    private _origin = (getPosATL _player) vectorAdd [0, SPACING, 0];
    private _count = 0;
    {
        private _class = _x;
        if !( isClass (configFile >> "CfgVehicles" >> _class) ) then { ["unknown", _class] call _log; continue };
        private _position = _origin vectorAdd [(_count mod COLUMNS) * SPACING, floor (_count / COLUMNS) * SPACING, 0];
        _position set [2, 0];
        private _tower = create3DENEntity ["Object", _class, _position, true];
        if (isNull _tower) then { ["failed", _class] call _log; continue };
        _count = _count + 1;
        _tower set3DENAttribute ["position", _position];
        uiSleep 0.1;

        // the place in the list, else the top of the highest ladder, else the ground beside the tower
        private _entry = [_tower] call (uiNamespace getVariable "towerplace_fnc_entry");
        private _spot = getArray (_entry >> "cabinetPosition");
        private _dir = getNumber (_entry >> "cabinetDir");
        private _from = "list";
        private _place = [];
        if (_spot isNotEqualTo []) then {
            _place = ASLToATL (_tower modelToWorldWorld _spot);
        } else {
            private _ends = [];
            {
                { _ends pushBack ASLToATL (_tower modelToWorldWorld (_tower selectionPosition [_x, "Memory"])) } forEach (_x select [0, 2]);
            } forEach (getArray (configOf _tower >> "ladders") select { _x isEqualType [] });
            _ends = [_ends, [], { _x select 2 }, "DESCEND"] call BIS_fnc_sortBy;
            _from = ["ladder", "ground"] select (_ends isEqualTo []);
            _place = if (_ends isEqualTo []) then { _position vectorAdd [4, 0, 0] } else { (_ends select 0) vectorAdd [1, 0, 0] };
        };

        private _cabinet = create3DENEntity ["Object", CABINET, _place, true];
        _cabinet set3DENAttribute ["position", _place];
        _cabinet set3DENAttribute ["rotation", [0, 0, _dir]];
        if (!isNull _entry) then {
            _cabinet set3DENAttribute ["acrex_housings_racks", getNumber (_entry >> "racks")];
            _cabinet set3DENAttribute ["acrex_housings_mounting", getText (_entry >> "mounting")];
        };
        private _layer = -1 add3DENLayer (_class select [5]);
        _tower set3DENLayer _layer;
        _cabinet set3DENLayer _layer;
        ["setup", _class, _from, _place joinString ","] call _log;
    } forEach TOWERS;
    uiSleep 1;
    // also shows in the RPT that the places from the list come out again as they went in
    call (uiNamespace getVariable "towerplace_fnc_export");
    ["ready", str _count] call _log;
    ["Move the cabinets, then save the mission: the places go to the clipboard and the log", 0, 10] call BIS_fnc_3DENNotification;
};
