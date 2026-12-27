#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()

params ["_params", "_function", ["_location", []]];

// Managed location calls return here on the selected server or HC. Claim the
// generation on the server before creating objects and acknowledge after cleanup.
if (_location isNotEqualTo [] && {isRemoteExecuted} && {remoteExecutedOwner == 2}) exitWith {
    private _marker = _params#0;
    _location params ["_generation", "_side", "_revision"];
    private _grantKey = _marker + "_TEH_spawnGrant";
    ["TEH_locationPrimary", [_marker, _generation, "claim", _side, _revision]] call CBA_fnc_serverEvent;
    private _grant = spawner getVariable [_grantKey, [0, false]];
    waitUntil {
        if (_grant#0 >= _generation || {spawner getVariable [_marker + "_TEH_spawnId", 0] > _generation}) exitWith { true };
        sleep 0.05;
        _grant = spawner getVariable [_grantKey, [0, false]];
        false
    };
    if (_grant#0 != _generation || {!(_grant#1)}) exitWith {};
    if (spawner getVariable [_marker, 2] == 2 || {sidesX getVariable [_marker, sideUnknown] != _side}
        || {spawner getVariable [_marker + "_TEH_ownerRevision", 0] != _revision}) exitWith {
        ["TEH_locationPrimary", [_marker, _generation, "skipped"]] call CBA_fnc_serverEvent;
    };

    _params call (missionNamespace getVariable _function);
    ["TEH_locationPrimary", [_marker, _generation, "done"]] call CBA_fnc_serverEvent;
};

if (!isServer) exitWith {};
if (isRemoteExecuted && {_location isNotEqualTo []}) exitWith {};
Info_2("Scheduled function: %1, Function params: %2",_function,_params);

private _targetID = 2;
if (hcArray isNotEqualTo []) then {
    private _min = ({local _x} count allUnits) * 2; // use server too when it's quiet
    {
        private _hcID = _x;
        private _num = {owner _x == _hcID} count allUnits;
        if (_num < _min) then {
            _targetID = _hcID;
            _min = _num;
        };
    } forEach hcArray;
    Info_2("Executing on machine ID %1, minimum units %2",_targetID,_min);
};

if (_location isNotEqualTo []) exitWith {
    (TEH_locationSpawns get (_params#0)) set [3, _targetID];
    [_params, _function, _location] remoteExec ["A3A_fnc_scheduler", _targetID];
};
_params remoteExec [_function, _targetID];
