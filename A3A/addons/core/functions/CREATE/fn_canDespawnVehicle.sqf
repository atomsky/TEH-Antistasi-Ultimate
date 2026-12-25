params ["_vehicle"];

if (isNull _vehicle || {_vehicle getVariable ["ownerSide", sideUnknown] == teamPlayer}) exitWith { false };
if (_vehicle getVariable ["A3A_RTBAbandoned", false]) exitWith { false };
if (!isNull attachedTo _vehicle || {!isNull ropeAttachedTo _vehicle}) exitWith { false };

// Keep vehicles carrying casualties, captives or rebel units available.
private _crew = crew _vehicle;
if (_crew isNotEqualTo [] && {!local _vehicle}) exitWith { false };
_crew findIf { isPlayer _x || {side group _x == teamPlayer} || {!(_x call A3A_fnc_canFight)} } == -1
