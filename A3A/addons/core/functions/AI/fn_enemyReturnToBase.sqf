/*
    Return an enemy group to a friendly location, or assign it to the captured garrison.
    Params: group, optional garrison marker, hold captured marker, retreat after losses.
    Scheduled, on the group owner.
*/
#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()

params ["_group", ["_garrisonMarker", ""], ["_holdCaptured", false], ["_retreat", false]];

if (isNull _group || {units _group isEqualTo []}) exitWith {};
if (!local _group) exitWith { _this remoteExec ["A3A_fnc_enemyReturnToBase", leader _group] };
if (!isNil {_group getVariable "A3A_RTBRetreat"} || {_group getVariable ["A3A_garrisonMarker", ""] != ""}) exitWith {};

private _side = side _group;
private _fnc_base = {
    params ["_position", "_bases"];
    private _friendly = _bases select { sidesX getVariable [_x, sideUnknown] == _side };
    if (_friendly isEqualTo []) exitWith { "" };
    private _inactive = _friendly select { spawner getVariable [_x, 2] == 2 };
    [[_inactive, _friendly] select (_inactive isEqualTo []), _position] call BIS_fnc_nearestPosition
};

private _fnc_setWaypoint = {
    params ["_marker"];
    { deleteWaypoint _x } forEachReversed waypoints _group;
    private _waypoint = _group addWaypoint [markerPos _marker, 0];
    _waypoint setWaypointType "MOVE";
    _waypoint setWaypointCompletionRadius 40;
    _waypoint setWaypointSpeed (["NORMAL", "FULL"] select _retreat);
    _group setBehaviourStrong "AWARE";
    _group setCurrentWaypoint _waypoint;
};

private _fnc_canWalk = {
    params ["_unit"];
    alive _unit && {!isPlayer _unit} && {isNull objectParent _unit} && {_unit call A3A_fnc_canFight}
};

private _units = units _group;
private _vehicles = [];
{
    private _vehicle = objectParent _x;
    if (isNull _vehicle || {driver _vehicle != _x} || {!canMove _vehicle} || {isPlayer _x}
        || {!(_x call A3A_fnc_canFight)} || {_vehicle getVariable ["A3A_RTBAbandoned", false]}
        || {_vehicle getVariable ["ownerSide", teamPlayer] != _side}) then { continue };
    _vehicles pushBackUnique _vehicle;
} forEach _units;

private _vehicle = objNull;
if (_vehicles isNotEqualTo []) then {
    if (count _vehicles == 1 && {_units findIf {objectParent _x != _vehicles#0} == -1}) then {
        _vehicle = _vehicles#0;
    } else {
        {
            private _crew = (crew _x) select { group _x == _group && {alive _x} && {!isPlayer _x} && {!(_x getVariable ["surrendered", false])} };
            if (_crew isEqualTo []) then { continue };
            private _crewGroup = createGroup [_side, true];
            if (isNull _crewGroup) then { continue };
            _crew joinSilent _crewGroup;
            [_crewGroup, "", false, _retreat] spawn A3A_fnc_enemyReturnToBase;
        } forEach _vehicles;
    };
};
if (isNull _group || {units _group isEqualTo []}) exitWith {};

private _aiHandle = _group getVariable "A3A_AIScriptHandle";
if (!isNil "_aiHandle") then { terminate _aiHandle; _group setVariable ["A3A_AIScriptHandle", nil] };

// Victors may stay as the garrison of an active captured location.
private _footIndex = (units _group) findIf { [_x] call _fnc_canWalk };
if (isNull _vehicle && {_footIndex != -1} && {_garrisonMarker != ""} && {!_retreat || {_holdCaptured}}
    && {sidesX getVariable [_garrisonMarker, sideUnknown] == _side}
    && {spawner getVariable [_garrisonMarker, 2] != 2}
    && {((units _group)#_footIndex) distance2D (markerPos _garrisonMarker) < ([100, 500] select _holdCaptured)}
    && {_holdCaptured || {([_garrisonMarker] call A3A_fnc_garrisonSize) > count (garrison getVariable [_garrisonMarker, []])}}) exitWith {
    { deleteWaypoint _x } forEachReversed waypoints _group;
    [_group, _garrisonMarker] call A3A_fnc_enemyGarrison;
};

_group setVariable ["A3A_RTBRetreat", _retreat, true];
_group deleteGroupWhenEmpty true;
{
    if (!isNil {_x getVariable "spawner"}) then { _x setVariable ["spawner", nil, true] };
    if (_x getVariable ["incapacitated", false] || {lifeState _x == "INCAPACITATED"}) then {
        [_x, true] call A3A_fnc_enemyRTBRecovery;
    };
} forEach units _group;

if (!isNull _vehicle) exitWith {
    private _bases = [airportsX + outposts + milbases + seaports, airportsX + ["CSAT_carrier", "NATO_carrier"]] select (_vehicle isKindOf "Air");
    private _driver = driver _vehicle;
    private _marker = [_vehicle, _bases] call _fnc_base;
    if (_marker != "") then {
        _group selectLeader _driver;
        _vehicle setVariable ["A3A_RTBVehicle", [_marker, markerPos _marker, _driver], true];
        [_marker] call _fnc_setWaypoint;
        [_vehicle] spawn A3A_fnc_vehDespawner;

        private _canDrive = true;
        waitUntil {
            sleep 15;
            _canDrive = alive _vehicle && {canMove _vehicle} && {driver _vehicle == _driver} && {_driver call A3A_fnc_canFight};
            isNull _group || {!local _group} || {!_canDrive}
                || {_vehicle getVariable ["ownerSide", teamPlayer] != _side}
                || {sidesX getVariable [_marker, sideUnknown] != _side}
        };
        if (alive _vehicle && {!_canDrive} && {_vehicle getVariable ["ownerSide", teamPlayer] == _side}) then {
            _vehicle setVariable ["A3A_RTBAbandoned", true, true];
        };
        if (!isNull _vehicle) then { _vehicle setVariable ["A3A_RTBVehicle", nil, true] };
        if (!isNull _group) then {
            _group setVariable ["A3A_RTBRetreat", nil, true];
            if (units _group findIf { _x call A3A_fnc_canFight } != -1) then {
                [_group, "", false, _retreat] spawn A3A_fnc_enemyReturnToBase;
            };
        };
    } else {
        _group setVariable ["A3A_RTBRetreat", nil, true];
    };
};

// Healthy passengers leave a stopped, abandoned ground vehicle on their own.
{
    private _parent = objectParent _x;
    if (!isNull _parent && {_parent isKindOf "LandVehicle"} && {abs speed _parent < 5} && {_x call A3A_fnc_canFight}
        && {!canMove _parent || {!((driver _parent) call A3A_fnc_canFight)} || {_parent getVariable ["A3A_RTBAbandoned", false]}}) then {
        unassignVehicle _x;
        [_x] orderGetIn false;
        doGetOut _x;
    };
} forEach units _group;

private _bases = outposts + airportsX + milbases + resourcesX + factories + seaports;
private _marker = [leader _group, _bases] call _fnc_base;
private _position = [];
private _regroupUntil = -1;
private _near = false;
private _deadline = 0;
while {_marker != "" && {local _group} && {units _group isNotEqualTo []}} do {
    if (_position isEqualTo []) then {
        _position = markerPos _marker;
        _deadline = time + 600 + ((leader _group) distance2D _position);
        [_marker] call _fnc_setWaypoint;
    };

    if (sidesX getVariable [_marker, sideUnknown] != _side) then {
        _marker = [leader _group, _bases] call _fnc_base;
        _position = [];
        _near = false;
        _regroupUntil = -1;
        continue;
    };
    if (time > _deadline) exitWith {};

    private _leader = leader _group;
    private _hasFighters = true;
    if !([_leader] call _fnc_canWalk) then {
        private _walkers = units _group select { [_x] call _fnc_canWalk };
        if (_walkers isNotEqualTo []) then {
            _group selectLeader (_walkers#0);
        } else {
            _hasFighters = units _group findIf { _x call A3A_fnc_canFight } != -1;
        };
    };
    if (!_hasFighters) exitWith {};

    private _distance = (leader _group) distance2D _position;
    _near = _near || {_distance <= 200};
    if (_distance <= 100 && {_regroupUntil < 0}) then {
        _regroupUntil = time + ([30, 0] select _retreat);
    };
    if (_regroupUntil >= 0 && {time >= _regroupUntil} && {spawner getVariable [_marker, 2] == 2}) then {
        isNil {
            if (local _group && {sidesX getVariable [_marker, sideUnknown] == _side} && {spawner getVariable [_marker, 2] == 2}) then {
                // Leave the leader in place while there are still other walkers outside the arrival area.
                private _walkers = units _group select { [_x] call _fnc_canWalk };
                private _waitForOthers = _walkers findIf { _x distance2D _position > 100 } != -1;
                {
                    if ((_x != leader _group || {!_waitForOthers}) && {_x distance2D _position <= 100}) then {
                        deleteVehicle _x;
                    };
                } forEach _walkers;
            };
        };
    };
    sleep ([30, 5] select _near);
};

if (!isNull _group) then {
    _group setVariable ["A3A_RTBRetreat", nil, true];
    if (!local _group && {units _group isNotEqualTo []}) then {
        [_group, "", false, _retreat] remoteExec ["A3A_fnc_enemyReturnToBase", leader _group];
    };
};
