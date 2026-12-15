/*
* Author: Zorn
* Builds the scene of a relay test around mptest_scenePos.
*
* Arguments:
* 0: Test id <STRING>
*
* Return Value:
* Scene complete <BOOL>
*
* Example:
* ["Z03"] call mptest_fnc_sceneRelays;
*
* Public: No
*/

params ["_id"];

mptest_relayCheck = nil;

// a tower, ready when its radio has an ID: ACRE2 needs a moment for that
private _fnc_tower = {
    params ["_class", "_distance", "_bearing"];
    private _tower = createVehicle [_class, mptest_scenePos getPos [_distance, _bearing], [], 0, "CAN_COLLIDE"];
    mptest_sceneObjects pushBack _tower;
    private _end = diag_tickTime + 30;
    waitUntil { uiSleep 0.2; (_tower call mptest_fnc_towerRadio) isNotEqualTo "" || { diag_tickTime > _end } };
    (_tower call mptest_fnc_towerRadio) isNotEqualTo ""
};

switch ( _id ) do {
    // the player is game master; what they place belongs to the scene
    case "Z01": {
        if ( isNull getAssignedCuratorLogic player ) then {
            private _curator = (createGroup sideLogic) createUnit ["ModuleCurator_F", [0, 0, 0], [], 0, "NONE"];
            _curator setVariable ["Addons", 3, true];
            _curator setVariable ["Forced", 0, true];
            _curator addCuratorAddons activatedAddons;
            _curator addEventHandler ["CuratorObjectPlaced", {
                params ["", "_object"];
                if ( mptest_scene isNotEqualTo "" ) then { mptest_sceneObjects pushBack _object };
            }];
            uiSleep 1;
            player assignCurator _curator;
            private _end = diag_tickTime + 10;
            waitUntil { uiSleep 0.2; !isNull getAssignedCuratorLogic player || { diag_tickTime > _end } };
        };
        !isNull getAssignedCuratorLogic player
    };
    case "Z02": {
        private _medium = ["acrex_relay_medium", 45, -30] call _fnc_tower;
        private _large = ["acrex_relay_large", 55, 30] call _fnc_tower;
        _medium && _large
    };
    case "Z03": { ["acrex_relay_medium", 12, 0] call _fnc_tower };
    case "Z04": {
        private _ready = ["acrex_relay_medium", 15, 0] call _fnc_tower;
        (mptest_sceneObjects select 0) addAction [localize "STR_mptest_ui_destroy", { (_this select 0) setDamage 1 }, nil, 6, true, true, "", "alive _target", 50];
        _ready
    };
    default { false };
}
