params ["_unit", "_knockedOut"];

if (isPlayer _unit || {!alive _unit}) exitWith { false };
private _group = group _unit;
if (_knockedOut) exitWith {
    if (isNull _group) exitWith { false };
    private _retreat = _group getVariable "A3A_RTBRetreat";
    if (!isNil "_retreat") then { _unit setVariable ["A3A_RTBWake", [_group, _retreat], true] };
    false
};

private _order = _unit getVariable ["A3A_RTBWake", []];
if (_order isEqualTo []) exitWith { false };
_unit setVariable ["A3A_RTBWake", nil, true];
_order params ["_originalGroup", "_retreat"];
if (isNull _group || {_group != _originalGroup}
    || {_unit getVariable ["surrendered", false]} || {_group getVariable ["A3A_garrisonMarker", ""] != ""}) exitWith { false };

// Only isolated survivors of a retreat consider surrendering on wake-up.
private _shouldSurrender = _retreat && {
    private _side = side _group;
    private _nearby = (_unit nearEntities ["Man", 50]) select { _x != _unit && {_x call A3A_fnc_canFight} };
    private _hasFriend = _nearby findIf {_side getFriend (side group _x) >= 0.6 && {side group _x != civilian}} != -1;
    private _hasEnemy = _nearby findIf {_side getFriend (side group _x) < 0.6 && {side group _x != civilian}} != -1;
    !_hasFriend && {_hasEnemy}
};
if (_shouldSurrender) exitWith { [_unit] spawn A3A_fnc_surrenderAction; true };
if (isNil {_group getVariable "A3A_RTBRetreat"}) then {
    [_group, "", false, _retreat] spawn A3A_fnc_enemyReturnToBase;
};
false
