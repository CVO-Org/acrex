#include "..\script_component.hpp"

// the list of relays, sent to every client (also to players joining later)
if (isServer && { isNil QGVAR(relays) }) then {
    missionNamespace setVariable [ QGVAR(relays), [], true ];
};

if !(hasInterface) exitWith {};

call FUNC(registerSignalFunc);
