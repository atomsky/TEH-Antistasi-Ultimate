params ["_mechanic","_mechanicsCar"];

_mechanic setVariable ["TEH_CivRole", "Mechanic", true];

removeAllWeapons _mechanic;
removeAllItems _mechanic;
removeAllAssignedItems _mechanic;
removeUniform _mechanic;
removeVest _mechanic;
removeBackpack _mechanic;
removeHeadgear _mechanic;
removeGoggles _mechanic;

_mechanic forceAddUniform selectRandom (A3A_faction_civ getOrDefault ["TEH_mechanicUniforms", ["U_C_Mechanic_01_F"]]);

private _mechanicHeadgears = A3A_faction_civ getOrDefault ["TEH_mechanicHeadgears", ["H_Cap_red"]];

if (_mechanicHeadgears isNotEqualTo []) then {
	_mechanic addHeadgear selectRandom _mechanicHeadgears;
};

// Put mechanic into the car, then kick him out so he ends up naturally near it.
_mechanic disableAI "PATH";
_mechanic setUnitPos "MIDDLE";
_mechanic moveInDriver _mechanicsCar;
[_mechanic] allowGetIn false;
moveOut _mechanic;

_mechanic setDir ([_mechanic, _mechanicsCar] call BIS_fnc_dirTo);
_mechanic doWatch (getPosATL _mechanicsCar);
doStop _mechanic;

// Semi-broken, but not a burning wreck.
_mechanicsCar setFuel (0.1 + random 0.35);
_mechanicsCar setDamage (0.66);

private _hitPoints = (getAllHitPointsDamage _mechanicsCar) param [0, []];

if ("HitEngine" in _hitPoints) then {
    _mechanicsCar setHitPointDamage ["HitEngine", 0.35 + random 0.35];
};

private _wheelHitPoints = _hitPoints select {
    (toLowerANSI _x) find "wheel" != -1
};

if !(_wheelHitPoints isEqualTo []) then {
    _mechanicsCar setHitPointDamage [selectRandom _wheelHitPoints, 0.65 + random 0.3];
};
_mechanicsCar lock true;

[_mechanic] remoteExecCall ["A3A_fnc_setupMechanicActions", 0, _mechanic];

_mechanicsCar;
