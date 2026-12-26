params ["_press"];

_press setVariable ["TEH_CivRole", "Press", true];
[_press] spawn A3A_fnc_civilianInitEH;
[group _press, "Patrol_Area", 5, 50, 300, false, [], false] call A3A_fnc_patrolLoop;
