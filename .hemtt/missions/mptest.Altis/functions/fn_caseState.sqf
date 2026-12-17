/*
* Author: Zorn
* What this machine knows about a portable relay case (addon relay_portable), for mptest_fnc_scenarioCase.
* Runs on the server and on clients.
*
* Arguments:
* 0: Relay case <OBJECT>
* 1: Ground spike <OBJECT>
* 2: Radio ID, asked for its antenna state <STRING>
*
* Return Value:
* [case exists, rack IDs, all of them on ACRE2's list of IDs sent at once, mounted radios, radio connected according to the case,
*  radio connected according to the ground spike ("gone" without one), antenna state of the radio [connected, this ground spike] ([] without one),
*  ends of cables in the mission, ropes on them] <ARRAY>
*
* Example:
* [_case, _gsa, "acre_prc152_id_1"] call mptest_fnc_caseState
*
* Public: No
*/

params ["_case", "_gsa", "_radio"];

private _racks = if ( isNull _case ) then { [] } else { [_case] call acre_sys_rack_fnc_getVehicleRacks };
private _priority = missionNamespace getVariable ["acre_sys_data_forceHighPriorityIds", []];

private _state = if ( _radio isEqualTo "" || { !([_radio] call acre_sys_data_fnc_isRadioInitialized) } ) then { [] } else { [_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent };
if ( isNil "_state" || { !(_state isEqualType []) } || { _state isEqualTo [] } ) then { _state = [] } else {
    _state = [_state select 0, !isNull _gsa && { (_state param [1, objNull]) isEqualTo _gsa }];
};

private _ends = allMissionObjects "acre_sys_core_connectorHelper";
private _ropes = 0;
{ _ropes = _ropes + count ropes _x } forEach _ends;

[
    !isNull _case,
    _racks,
    _racks isNotEqualTo [] && { _racks findIf { !(_x in _priority) } == -1 },
    ([_case] call acrex_racks_fnc_getRadios) - [""],
    if ( isNull ([_case] call acrex_racks_fnc_getExternalAntenna) ) then { "" } else { ([_case] call acrex_racks_fnc_getRadios) param [0, ""] },
    if ( isNull _gsa ) then { "gone" } else { _gsa getVariable ["acre_sys_gsa_connectedRadio", ""] },
    _state,
    count _ends,
    _ropes,
    // what this machine shows: the mounts in the slot, how far the lid is open; and who may reach the racks (ACRE2 state)
    ["empty", "prc77", "prc117f", "sem70", "prc152", "prc148"] select { _case animationSourcePhase ("mount_1_" + _x) == 0 },
    _case animationSourcePhase "lid",
    _racks apply { [_x, "getState", "allowed"] call acre_sys_data_fnc_dataEvent }
]
