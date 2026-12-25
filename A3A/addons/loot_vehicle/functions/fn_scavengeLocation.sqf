if (!isServer || {isRemoteExecuted}) exitWith {};
params ["_node"];

if (spawner getVariable [_node, 0] != 2 || {
    _node in citiesX && {spawner getVariable [_node + "_civ", 0] != 2}
}) exitWith {};
if !(sidesX getVariable [_node, sideUnknown] in [teamPlayer, Occupants, Invaders]) exitWith {};

private _area = [_node] call loot_vehicle_fnc_scavengeArea;
_area params ["_centre", "_radius"];
private _classes = (call loot_vehicle_fnc_scavengeSourceClasses) - ["CAManBase"];
private _sources = (allDeadMen inAreaArray _area) + nearestObjects [_centre, _classes, _radius, true];

{
    if (spawner getVariable [_node, 0] != 2 || {
        _node in citiesX && {spawner getVariable [_node + "_civ", 0] != 2}
    }) exitWith {};

    private _processed = false;
    isNil { _processed = [_node, _x] call loot_vehicle_fnc_scavengeSource };
    if (_processed) then {
        sleep (round (missionNamespace getVariable ["TEH_scavengeDelay", 30]) max 10 min 60);
    };
} forEach _sources;
