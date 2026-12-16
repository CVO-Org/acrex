/*
* Author: Zorn
* Which way to show and hide a part of a housing reaches a player who joined late? One housing per way, each a new object that
* nothing else has touched, for mptest_fnc_scenarioOnly. They are made before client 2 joins and then show the mount of
* the AN/PRC-152; after the join they go back to the empty one.
*
* Arguments:
* 0: "ways", "do" or "read" <STRING>
* 1: Housings, one per way <ARRAY> (do, read)
* 2: Show the mount of the AN/PRC-152, false: the empty one <BOOL> (do)
* 3: Also the ways that only the server does, on this machine <BOOL> (do, default: false)
*
* Return Value:
* ways: their names; do: [true]; read: per housing [animation source phase, animation phase] of the empty mount and of the one of
* the AN/PRC-152 <ARRAY>
*
* Example:
* ["do", _housings, true] call mptest_fnc_mountWays
*
* Public: No
*/

params ["_action", ["_housings", []], ["_mounted", true], ["_force", false]];

// [name, every machine does it and not only the server, the command]
private _ways = [
    ["server: animate, instant",             false, { params ["_object", "_part", "_phase"]; _object animate [_part, _phase, true] }],
    ["server: animate",                      false, { params ["_object", "_part", "_phase"]; _object animate [_part, _phase] }],
    ["server: animateSource, instant",       false, { params ["_object", "_part", "_phase"]; _object animateSource [_part, _phase, true] }],
    ["server: animateSource",                false, { params ["_object", "_part", "_phase"]; _object animateSource [_part, _phase] }],
    ["every machine: animate, instant",       true, { params ["_object", "_part", "_phase"]; _object animate [_part, _phase, true] }],
    ["every machine: animateSource, instant", true, { params ["_object", "_part", "_phase"]; _object animateSource [_part, _phase, true] }],
    ["every machine: animateSource",          true, { params ["_object", "_part", "_phase"]; _object animateSource [_part, _phase] }]
];

switch ( _action ) do {
    case "ways": { _ways apply { _x select 0 } };
    case "do": {
        isNil {
            {
                (_ways select _forEachIndex) params ["", "_everywhere", "_command"];
                if ( !isServer && { !_everywhere } && { !_force } ) then { continue };
                [_x, "mount_1_empty", parseNumber _mounted] call _command;
                [_x, "mount_1_prc152", parseNumber !_mounted] call _command;
            } forEach _housings;
        };
        // an empty answer counts as none
        [true]
    };
    case "read": {
        _housings apply {
            private _object = _x;
            ["mount_1_empty", "mount_1_prc152"] apply { [_object animationSourcePhase _x, _object animationPhase _x] }
        }
    };
    default { [] };
}
