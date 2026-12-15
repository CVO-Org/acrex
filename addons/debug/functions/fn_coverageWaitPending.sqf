#include "..\script_component.hpp"

/*
* Author: Zorn
* Waits for the open answers. With thousands of requests in flight an answer gets lost now and then: when none came
* for COVERAGE_RETRY_AFTER seconds, the open requests are sent again (at most COVERAGE_RETRIES times).
* Scheduled only.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call acrex_debug_fnc_coverageWaitPending
*
* Public: No
*/

for "_try" from 0 to COVERAGE_RETRIES do {
    GVAR(lastAnswer) = diag_tickTime;
    waitUntil { sleep 0.2; count GVAR(pending) == 0 || { diag_tickTime - GVAR(lastAnswer) > COVERAGE_RETRY_AFTER } || { GVAR(abort) } };
    if (count GVAR(pending) == 0 || { GVAR(abort) }) exitWith {};
    if (_try < COVERAGE_RETRIES) then {
        diag_log text format ["[acrex_debug] coverage: %1 answers missing - sending them again", count GVAR(pending)];
        // a copy: answers delete their request while this loop runs
        { if (_x in GVAR(pending)) then { [_x, _y] call FUNC(coverageSend) } } forEach +GVAR(pending);
    };
};
if (count GVAR(pending) > 0 && { !GVAR(abort) }) then {
    diag_log text format ["[acrex_debug] coverage: %1 answers lost (shown as unknown)", count GVAR(pending)];
};
