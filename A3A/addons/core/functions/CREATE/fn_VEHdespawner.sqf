#pragma hemtt ignore_variables ["_thisScript"]
params ["_veh", ["_checkNonRebel", false]];

if (_veh getVariable ["ownerSide", teamPlayer] == teamPlayer) exitWith {};			// don't use this for rebel vehicles
if (!isNil {_veh getVariable "inDespawner"}) exitWith {};
_veh setVariable ["inDespawner", true, true];
_veh setVariable ["A3A_despawnerHandle", _thisScript];

private _bases = [airportsX + outposts + seaports + milbases, airportsX + ["CSAT_carrier", "NATO_carrier"]] select (_veh isKindOf "Air");

while {alive _veh} do {
    sleep 60;
    if (!alive _veh || {_veh getVariable ["ownerSide", teamPlayer] == teamPlayer}) exitWith {};
    if (_veh getVariable ["A3A_RTBAbandoned", false]) exitWith {};

    // Validate and remove the same vehicle in one pass on its owner.
    private _deleted = false;
    isNil {
        if (!local _veh) exitWith {};

        private _vehSide = _veh getVariable ["ownerSide", sideUnknown];
        if (!(_veh isKindOf "StaticWeapon") && {!canMove _veh || {!((driver _veh) call A3A_fnc_canFight)}}) exitWith {};
        private _order = _veh getVariable ["A3A_RTBVehicle", []];
        private _atBase = if (_order isEqualTo []) then {
            _bases findIf { sidesX getVariable [_x, sideUnknown] == _vehSide && {_veh distance2D (markerPos _x) <= 200} } != -1
        } else {
            _order params ["_marker", "_position", "_driver"];
            driver _veh == _driver && {sidesX getVariable [_marker, sideUnknown] == _vehSide} && {_veh distance2D _position <= 200}
        };
        if (!_atBase) exitWith {};
        private _crew = crew _veh;
        if (_crew isEqualTo [] || {_crew findIf {side group _x != _vehSide} != -1} || {!([_veh] call A3A_fnc_canDespawnVehicle)}) exitWith {};
        if ([distanceSPWN, 1, _veh, teamPlayer] call A3A_fnc_distanceUnits) exitWith {};

        deleteVehicleCrew _veh;
        deleteVehicle _veh;
        _deleted = true;
    };
    if (_deleted) exitWith {};
};

if (!isNull _veh && {_veh getVariable ["A3A_despawnerHandle", scriptNull] isEqualTo _thisScript}) then {
    _veh setVariable ["A3A_despawnerHandle", nil];
    _veh setVariable ["inDespawner", nil, true];
};
