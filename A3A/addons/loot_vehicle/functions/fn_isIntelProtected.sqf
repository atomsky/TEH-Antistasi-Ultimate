params ["_source"];

(_source getVariable ["hasIntel", false])
    && {!surfaceIsWater position _source}
    && {floor ((getPosATL _source # 2) * 100) / 100 > -2}
