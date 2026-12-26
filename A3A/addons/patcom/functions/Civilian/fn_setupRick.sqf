params ["_rick"];

_rick setVariable ["TEH_CivRole", "Rick", true];
_rick setVariable ["TEH_RebelLoyalty", true, true];
removeUniform _rick;
removeVest _rick;
removeBackpack _rick;
removeHeadgear _rick;
removeGoggles _rick;

_rick forceAddUniform selectRandom (A3A_faction_civ getOrDefault ["TEH_rickUniforms", ["U_C_Man_casual_3_F"]]);
_rick addBackpack selectRandom (A3A_faction_civ getOrDefault ["TEH_rickBackpacks", ["B_CivilianBackpack_01_Sport_Green_F"]]);

private _rickHeadgears = A3A_faction_civ getOrDefault ["TEH_rickHeadgears", ["H_Bandanna_surfer_grn"]];

if (_rickHeadgears isNotEqualTo []) then {
	_rick addHeadgear selectRandom _rickHeadgears;
};
