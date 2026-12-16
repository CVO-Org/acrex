#include "..\script_component.hpp"

/*
* Author: Zorn
* Sets the radios in the racks of a relay to their starting channels (variable acrex_relay_channels, set by
* acrex_relay_fnc_addRelayRacks). Each rack once, so a channel changed by a player stays. Runs on one player's machine:
* a dedicated server doesn't know the radios.
*
* Arguments:
* 0: Rack object of the relay <OBJECT>
*
* Return Value:
* Every starting channel is set <BOOL>
*
* Example:
* [_terminal] call acrex_relay_fnc_setRackChannels
*
* Public: No
*/

params ["_object"];

private _wanted = _object getVariable [QGVAR(channels), []];      // [[rack class, radio class, channel], ...]
private _done = +(_object getVariable [QGVAR(channelsDone), []]); // [[rack ID, index in _wanted], ...]
private _before = count _done;

{
    private _rackId = _x;
    if (_done findIf { (_x select 0) == _rackId } != -1) then { continue };

    private _radioId = toLower ([_rackId] call acre_sys_rack_fnc_getMountedRadio);
    if !("_id_" in _radioId) then { continue };

    // a rack of this kind whose channel no other rack has got: they come in any order
    private _rackClass = [_rackId] call acre_sys_rack_fnc_getRackBaseClassname;
    private _radioClass = [_radioId] call acre_sys_radio_fnc_getRadioBaseClassname;
    private _taken = _done apply { _x select 1 };
    private _index = -1;
    {
        if ((_x select 0) == _rackClass && { (_x select 1) == _radioClass } && { !(_forEachIndex in _taken) }) exitWith { _index = _forEachIndex };
    } forEach _wanted;
    if (_index == -1) then { continue };

    // ACRE2 limits the channel too, but the AN/PRC-148 then shows another group than the one it is on
    private _channel = (_wanted select _index) select 2;
    private _last = count ([_radioId, "getState", "channels"] call acre_sys_data_fnc_dataEvent);
    if (_channel > _last) then {
        WARNING_3("relay radio %1 has no channel %2 - using its last one %3",_radioId,_channel,_last);
        _channel = _last;
    };
    [_radioId, _channel] call acre_api_fnc_setRadioChannel;
    _done pushBack [_rackId, _index];
} forEach ([_object] call acre_sys_rack_fnc_getVehicleRacks);

if (count _done != _before) then { _object setVariable [QGVAR(channelsDone), _done, true] };

count _done >= count _wanted
