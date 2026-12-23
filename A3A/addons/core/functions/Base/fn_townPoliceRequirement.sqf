params ["_town"];

private _population = (A3A_townData getOrDefault [_town, []]) param [0, 0];
private _capacity = [_town] call A3A_fnc_getGarrisonLimit;
if (_capacity < 0) then {
    _capacity = round (missionNamespace getVariable ["TEH_policeUnlimitedCap", 20]);
};

(ceil ((_population max 0) / (missionNamespace getVariable ["TEH_policeResidentsPerUnit", 100]))) min _capacity
