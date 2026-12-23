params ["_source"];

loadAbs _source == 0
    && {!(_source isKindOf "ReammoBox_F")}
    && {!(_source isKindOf "Car")}
    && {!(_source isKindOf "B_CargoNet_01_ammo_F")}
