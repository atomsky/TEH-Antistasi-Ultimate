if (!isServer || {isRemoteExecuted}) exitWith {};
waitUntil { sleep 1; !isNil "serverInitDone" };

private _workers = createHashMap;
while {true} do {
    private _sources = +allDeadMen;
    {
        _sources insert [-1, allMissionObjects _x, true];
    } forEach ((call loot_vehicle_fnc_scavengeSourceClasses) - ["CAManBase"]);
    if (_sources isEqualTo []) then {
        sleep 5;
        continue;
    };

    {
        private _node = _x;
        if (spawner getVariable [_node, 0] == 2 && {scriptDone (_workers getOrDefault [_node, scriptNull])}) then {
            private _side = sidesX getVariable [_node, sideUnknown];
            if (_side in [teamPlayer, Occupants, Invaders]) then {
                private _area = [_node] call loot_vehicle_fnc_scavengeArea;
                private _nearby = _sources inAreaArray _area;
                if (_nearby isNotEqualTo []) then {
                    _workers set [_node, [_node, _nearby] spawn {
                        params ["_node", "_sources"];
                        {
                            if (spawner getVariable [_node, 0] != 2) exitWith {};
                            private _processed = false;
                            isNil { _processed = [_node, _x] call loot_vehicle_fnc_scavengeSource };
                            if (_processed) then {
                                sleep (round (missionNamespace getVariable ["TEH_scavengeDelay", 30]) max 10 min 60);
                            };
                        } forEach _sources;
                    }];
                };
            };
        };
        sleep 0.1;
    } forEach ((markersX + milAdministrationsX) - ["Synd_HQ"]);
    sleep 5;
};
