#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns whether a mounted radio is ready to be connected to a ground spike, on this machine.
* A rack first holds the class of its radio, until ACRE2 has given the radio an ID. The client that sets a new radio up
* then resets its ground spike connection (sys_gsa fnc_initRadio), and the server gets that up to 5 s later: it would
* overwrite a connection made before. So the radio is ready once this machine has got that first state.
* Radios put into a container through ACRE2's component cargo (sys_server fnc_doAddComponentCargo) never get it:
* acrex_relay_portable_fnc_connectServer therefore only waits READY_TIMEOUT for it.
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* Ready <BOOL>
*
* Example:
* ["acre_prc152_id_1"] call acrex_relay_portable_fnc_isRadioReady
*
* Public: No
*/

params [["_radio", "", [""]]];

_radio isNotEqualTo ""
// asked first: ACRE2 logs a warning for every state of a radio it does not know
&& { [_radio] call acre_sys_data_fnc_isRadioInitialized }
&& { !isNil { [_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent } }
