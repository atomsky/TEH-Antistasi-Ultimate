params["_unit"];

if (isNil {_unit getVariable "originalSide"}) then {
    _unit setVariable ["originalSide", side group _unit, true];
};
_unit setVariable ["respawning",false];
[_unit] remoteExecCall ["A3A_fnc_punishment_FF_addEH",_unit,false];
_unit addEventHandler ["HandleDamage", A3A_fnc_handleDamage];
