/*  
    Garrison enemy group at marker and patrol or despawn

Scope: Server or HC
Environment: Scheduled, should be spawned

Parameters:
    <GROUP> Group to order
    <STRING> Nearby friendly marker to garrison
*/

#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()
#pragma hemtt ignore_variables ["_thisScript"]

params ["_group", "_marker"];

if (isNull _group || {units _group isEqualTo []}) exitWith {};
if (!local _group) exitWith {
    Error("Called with non-local group");
    _this remoteExec ["A3A_fnc_enemyGarrison", leader _group];
};
if (_group getVariable ["A3A_garrisonMarker", ""] != "") exitWith {};
if (sidesX getVariable _marker != side _group) exitWith {
    Error("Target marker changed side, switching to RTB");
    [_group] spawn A3A_fnc_enemyReturnToBase;
};
private _units = units _group select {
    alive _x && {!isPlayer _x} && {!(_x getVariable ["surrendered", false])} && {!isNil {_x getVariable "unitType"}}
};
if (_units isEqualTo []) exitWith {};
_group setVariable ["A3A_garrisonMarker", _marker, true];

private _side = side _group;
private _revision = spawner getVariable [_marker + "_TEH_ownerRevision", 0];
([_marker, _side, _revision, _group] call TEH_fnc_registerLocationWorker) params ["_generation", "_ticket"];
if (_ticket == "-") exitWith {
    _group setVariable ["A3A_garrisonMarker", nil, true];
    [_group] spawn A3A_fnc_enemyReturnToBase;
};

if (leader _group distance2D markerPos _marker > 500) then {
    ServerInfo_1("Warning: Garrisoning group %1m from marker",leader _group distance2D markerPos _marker);
};

// Remove from other AI script
private _AIScriptHandle = _group getVariable "A3A_AIScriptHandle";
if (!isNil "_AIScriptHandle") then { terminate _AIScriptHandle; _group setVariable ["A3A_AIScriptHandle", nil]; };

// Remove from despawner
private _despawnerHandle = _group getVariable "A3A_despawnerHandle";
if (!isNil "_despawnerHandle") then { terminate _despawnerHandle; _group setVariable ["A3A_despawnerHandle", nil]; };

ServerDebug_2("Adding group %1 to garrison at %2",_group,_marker);

// Add units to the garrison list
private _unitTypes = _units apply { _x getVariable "unitType" };
[_unitTypes, _side, _marker, 0] remoteExec ["A3A_fnc_garrisonUpdate", 2];

// Pay resource cost now if units were from the legacy/ambient pool
// Probably shouldn't happen, but whatever
private _legacyUnits = { _x getVariable ["A3A_resPool", "legacy"] == "legacy" } count _units;
if (_legacyUnits > 0) then {
    [_legacyUnits * -10, _side, "legacy"] remoteExec ["A3A_fnc_addEnemyResources", 2];
};

// Mark units as garrison
{
    _x setVariable ["A3A_resPool", "garrison", true];
    _x setVariable ["markerX", _marker, true];
    _x setVariable ["spawner", nil, true];
} forEach _units;

// Shitty but functional patrol routine
[_group, _marker] spawn {
    params ["_group", "_marker"];

    _group setVariable ["A3A_AIScriptHandle", _thisScript];

    private _mrkSize = (markerSize _marker # 0 + markerSize _marker # 1) / 2;
    private _wp = _group addWaypoint [markerPos _marker, 0];
    _wp setWaypointCompletionRadius 20;
    _group setCurrentWaypoint _wp;

    while {!isNull leader _group} do {
        if (unitReady leader _group) then {
            _wp setWaypointPosition [markerPos _marker, _mrkSize];
            _group setCurrentWaypoint _wp;
        };
        sleep 30;
    };
};

// Delete these troops when the garrison despawns
[_group, _marker, _side, _units, _revision, _generation, _ticket] spawn {
    params ["_group", "_marker", "_side", "_units", "_revision", "_generation", "_ticket"];
    _group deleteGroupWhenEmpty true; 
    _group setVariable ["A3A_despawnerHandle", _thisScript];
    private _lostLocation = {
        sidesX getVariable [_marker, sideUnknown] != _side
        || {spawner getVariable [_marker + "_TEH_ownerRevision", 0] != _revision}
    };
    waitUntil {
        isNull _group || {units _group isEqualTo []} || {spawner getVariable [_marker, 2] == 2} || {call _lostLocation}
        || {sleep 5; false}
    };
    private _lost = call _lostLocation;
    {
        if (!alive _x || {_x getVariable ["markerX", ""] != _marker}) then { continue };
        if (!_lost && {!isNull _group} && {group _x == _group} && {!isPlayer _x} && {isNull objectParent _x} && {_x call A3A_fnc_canFight}) then {
            deleteVehicle _x;
        } else {
            // A surviving casualty or transferred soldier still exists in the world.
            _x setVariable ["markerX", nil, true];
            if (!_lost) then {
                [_x getVariable "unitType", _side, _marker, -1] remoteExec ["A3A_fnc_garrisonUpdate", 2];
            };
        };
    } forEach _units;
    if (!isNull _group) then {
        _group setVariable ["A3A_garrisonMarker", nil, true];
        _group setVariable ["A3A_despawnerHandle", nil];
        if (_lost) then { [_group] spawn A3A_fnc_enemyReturnToBase };
    };
    if (_ticket != "") then {
        ["TEH_locationWorkerDone", [_marker, _generation, _ticket]] call CBA_fnc_serverEvent;
    };
};
