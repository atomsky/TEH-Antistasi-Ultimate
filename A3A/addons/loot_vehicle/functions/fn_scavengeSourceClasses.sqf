private _crateClasses = ["A3A_faction_occ", "A3A_faction_inv", "A3A_faction_riv"] apply {
    (missionNamespace getVariable [_x, createHashMap]) getOrDefault ["surrenderCrate", ""]
};

["CAManBase", "WeaponHolder", "WeaponHolderSimulated"] + (_crateClasses - [""])
