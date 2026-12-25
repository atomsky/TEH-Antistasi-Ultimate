params ["_vehicles", "_position", "_side"];

{
    if (_x distance2D _position > 200) then { continue };
    if (_x getVariable ["ownerSide", _side] != _side) then { continue };
    if !([_x] call A3A_fnc_canDespawnVehicle) then { continue };

    if (_x distance2D (_x getVariable ["originalPos", _position]) < 100) then {
        if (crew _x isNotEqualTo []) then { deleteVehicleCrew _x };
        deleteVehicle _x;
    } else {
        if !(_x isKindOf "StaticWeapon") then { [_x] spawn A3A_fnc_VEHdespawner };
    };
} forEach _vehicles;
