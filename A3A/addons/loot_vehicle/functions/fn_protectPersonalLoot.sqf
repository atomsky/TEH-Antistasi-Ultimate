params ["_unit", "_container"];

if (_unit != player || {isNull _container} || {_container getVariable ["LV_personalLoot", false]}) exitWith {};
if (["WeaponHolder", "WeaponHolderSimulated", "ReammoBox_F", "CAManBase"] findIf {_container isKindOf _x} != -1) then {
    _container setVariable ["LV_personalLoot", true, true];
};
