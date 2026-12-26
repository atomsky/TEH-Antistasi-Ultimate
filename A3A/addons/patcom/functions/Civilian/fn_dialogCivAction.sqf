/*
    Author:
        MaxxLite

    Description:
        Adds the action to dialog with _unit, handles broadcasting and JIP
    
    Params:
        _unit <Default: ObjNull>
    
    Dependencies:
        N/A
    
    Scope:
        Server, HC
    
    Environment:
        Unscheduled
    
    Usage:
        [_unit] call A3U_fnc_dialogCivAction;
    
    Return:
        N/A
*/



#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()

params [["_unit", objNull]];

if !(allowCivDialog) exitWith {false};

private _lowCiv = Faction(civilian) getOrDefault ["attributeLowCiv", false];
private _civNonHuman = Faction(civilian) getOrDefault ["attributeCivNonHuman", false];

if (_lowCiv || _civNonHuman) exitWith {false};

if (!isServer && hasInterface) exitWith {
    Error("Server-side function was not called on the server? Aborting");
};

// A role registrar also adds the common actions, using the same object-bound JIP entry.
private _function = switch (_unit getVariable ["TEH_CivRole", ""]) do {
    case "Bob": { "A3A_fnc_setupBobActions" };
    case "Rick": { "A3A_fnc_setupRickActions" };
    default { "A3A_fnc_dialogCiv" };
};

[_unit] remoteExecCall [_function, 0, _unit];
