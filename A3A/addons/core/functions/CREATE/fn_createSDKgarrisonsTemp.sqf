#include "..\..\script_component.hpp"
FIX_LINE_NUMBERS()

params ["_markerX", "_typeX"];

if !(_typeX isEqualType "") exitWith {};
private _generation = 0;
private _ticket = -1;
private _active = false;
isNil {
    if (sidesX getVariable [_markerX, sideUnknown] != teamPlayer || {spawner getVariable [_markerX, 2] == 2}) exitWith {};
    _active = true;
    private _cycle = (missionNamespace getVariable ["TEH_locationSpawns", createHashMap]) getOrDefault [_markerX, []];
    if (_cycle isNotEqualTo []) then {
        _generation = _cycle#0;
        TEH_nextLocationWorker = TEH_nextLocationWorker + 1;
        _ticket = TEH_nextLocationWorker;
        (_cycle#2) set [_ticket, []];
    };
};
if (_active) then {
    private _positionX = getMarkerPos _markerX;
    private _groups = [];
	
	//If unit is a crewman or a squad leader -> create new group
    private _groupX = if (_typeX == FactionGet(reb,"unitCrew") || _typeX == FactionGet(reb,"unitSL")) then {
        createGroup teamPlayer;
    } else {
		//select random available garrison group or create new if none available
		_groups = allGroups select {
            (leader _x getVariable ["markerX",""] == _markerX)
            and (count units _x < A3A_rebelGarrisonGroupSize) and (vehicle (leader _x) == leader _x)
            and (side _x == teamPlayer)				// can happen with surrendered enemy garrison
        };
		
		if (count _groups == 0) then {
			createGroup teamPlayer;
		} else {
			selectRandom _groups;
		};
    };

    private _unit = [_groupX, _typeX, _positionX, [], 0, "NONE"] call A3A_fnc_createUnit;
    [_unit,_markerX] call A3A_fnc_FIAinitBases;
    if (_typeX isEqualTo FactionGet(reb,"unitRifle")) then { [_markerX] remoteExec ["A3A_fnc_updateRebelStatics", 2] };

    private _mortar = objNull;
    if (_typeX == FactionGet(reb,"unitCrew")) then {
        _mortar = (FactionGet(reb,"staticMortars")) # 0 createVehicle _positionX;
        [_mortar] call A3A_fnc_artilleryAdd;

        _unit assignAsGunner _mortar;
        _unit moveInGunner _mortar;
        [_mortar, teamPlayer] call A3A_fnc_AIVEHinit;
    };

	//empty _groups means that the new group was created, send them walking
    if (count _groups == 0) then {
        [_groupX, "Patrol_Defend", 10, 150, -1, true, _positionX, true] call A3A_fnc_patrolLoop;
    };

    [_unit, _markerX, _mortar, _generation, _ticket] spawn {
        params ["_unit", "_markerX", "_mortar", "_generation", "_ticket"];
        waitUntil {sleep 1; !alive _unit || {spawner getVariable [_markerX, 2] == 2}};
        if (alive _unit) then {
            private _groupX = group _unit;
            if (!isNull _mortar && {!isPlayer gunner _mortar} && {_mortar getVariable ["ownerSide", teamPlayer] == teamPlayer}) then {
                deleteVehicle _mortar;
            };
            deleteVehicle _unit;
            if (units _groupX isEqualTo []) then {deleteGroup _groupX};
        };
        if (_ticket != -1) then {
            ["TEH_locationWorkerDone", [_markerX, _generation, _ticket]] call CBA_fnc_serverEvent;
        };
    };
};
