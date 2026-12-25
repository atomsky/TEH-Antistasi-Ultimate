if (!isServer || {isRemoteExecuted}) exitWith { false };
params ["_node", "_source"];

if (isNull _source || {spawner getVariable [_node, 0] != 2}) exitWith { false };
private _nodes = markersX + milAdministrationsX;
if !(_node in _nodes) exitWith { false };
private _side = sidesX getVariable [_node, sideUnknown];
if !(_side in [teamPlayer, Occupants, Invaders]) exitWith { false };

private _isBody = _source isKindOf "CAManBase";
private _isHolder = _source isKindOf "WeaponHolder" || {_source isKindOf "WeaponHolderSimulated"};
private _isLootCrate = _source getVariable ["LV_surrenderLoot", false];
if ((_isBody && {alive _source || {isPlayer _source} || {getPlayerUID _source != ""}})
    || {!(_isBody || _isHolder || _isLootCrate)}
    || {_source isKindOf "LandVehicle" || {_source isKindOf "Air"} || {_source isKindOf "Ship"}}
    || {_source in [boxX, vehicleBox]}
    || {!isNull objectParent _source || {!isNull attachedTo _source} || {!isNull ropeAttachedTo _source}}
    || {_source getVariable ["LV_personalLoot", false]}
    || {!isNil {_source getVariable "ownerX"}}
    || {_source getVariable ["TEH_PurchasedByUID", ""] != ""}
    || {_source getVariable ["A3A_JNA_cargoToArsenal_busy", false]}
    || {[_source] call loot_vehicle_fnc_isIntelProtected}) exitWith { false };

if (_source getVariable ["LV_scavenged", false]
    || {_source getVariable ["LV_isLooted", false]}
    || {_source getVariable ["LV_lootWrite", false]}) exitWith { false };

private _position = getPosATL _source;
private _area = [_node] call loot_vehicle_fnc_scavengeArea;
if !(_position inArea _area) exitWith { false };
private _radius = _area # 1;
private _overlap = _nodes select { _position distance2D (getMarkerPos _x) <= _radius };
if (_overlap findIf {
    _x == "Synd_HQ" || {spawner getVariable [_x, 0] != 2}
        || {_x in citiesX && {spawner getVariable [_x + "_civ", 0] != 2}}
} != -1) exitWith { false };
// Give a shared container to the nearest node, even when its side is ineligible.
if (([_overlap, _position] call BIS_fnc_nearestPosition) != _node) exitWith { false };

_source setVariable ["LV_scavenged", true];
if (_side == teamPlayer && {!([_source] call loot_vehicle_fnc_isEmptySource)}) then {
    private _loot = [_source] call loot_vehicle_fnc_extractLoot;
    private _arsenalItems = [objNull, false, _loot] call JN_fnc_arsenal_cargoToArray;
    _arsenalItems call JN_fnc_arsenal_addItem;
};
deleteVehicle _source;
true
