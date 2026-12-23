params ["_container"];

private _items = [];
private _backpacks = [];
private _ammo = [];

// Keep Loot Vehicle's existing item normalization for both destinations.
if (_container isKindOf "CAManBase") then {
    if (primaryWeapon _container != "") then {
        _items append (_container weaponAccessories primaryWeapon _container);
        _items pushBack ((primaryWeapon _container) call BIS_fnc_baseWeapon);
    };
    if (secondaryWeapon _container != "") then {
        _items append (_container weaponAccessories secondaryWeapon _container);
        _items pushBack ((secondaryWeapon _container) call BIS_fnc_baseWeapon);
        _items pushBack (secondaryWeapon _container);
    };
    if (handgunWeapon _container != "") then {
        _items append (_container weaponAccessories handgunWeapon _container);
        _items pushBack ((handgunWeapon _container) call BIS_fnc_baseWeapon);
    };
    _items append assignedItems [_container, true, true];

    _backpacks pushBack ((backpack _container) call BIS_fnc_basicBackpack);
    _items pushBack uniform _container;
    _items pushBack vest _container;
    {
        private _cont = _x;
        _ammo append magazinesAmmoCargo _cont;
        _items append itemCargo _cont;
        {
            _items pushBack (_x call BIS_fnc_baseWeapon);
        } forEach weaponCargo _cont;
        {
            _items append (_x select [1, 3]);
            if (_x select 4 isNotEqualTo []) then {
                _ammo pushBack (_x select 4);
            };
            if (_x select 5 isNotEqualTo []) then {
                _items pushBack (_x select 5 select 0);
            };
            _items pushBack (_x select 6);
        } forEach weaponsItemsCargo _cont;
        {
            _backpacks pushBack (_x call BIS_fnc_basicBackpack);
        } forEach backpackCargo _cont;
    } forEach [
        uniformContainer _container,
        backpackContainer _container,
        vestContainer _container
    ];
} else {
    _ammo append magazinesAmmoCargo _container;
    _items append itemCargo _container;
    {
        private _weap = _x call BIS_fnc_baseWeapon;
        _items pushBack _weap;
    } forEach weaponCargo _container;
    {
        _items append (_x select [1, 3]);
        if (_x select 4 isNotEqualTo []) then {
            _ammo pushBack (_x select 4);
        };
        if (_x select 5 isNotEqualTo []) then {
            _items pushBack (_x select 5 select 0);
        };
        _items pushBack (_x select 6);
    } forEach weaponsItemsCargo _container;
    {
        _backpacks pushBack (_x call BIS_fnc_basicBackpack);
    } forEach backpackCargo _container;
    {
        _items append itemCargo (_x select 1);
        _ammo append magazinesAmmoCargo (_x select 1);
        {
            _items pushBack (_x call BIS_fnc_baseWeapon);
        } forEach weaponCargo (_x select 1);
        {
            _items append (_x select [1, 3]);
            if (_x select 4 isNotEqualTo []) then {
                _ammo pushBack (_x select 4);
            };
            if (_x select 5 isNotEqualTo []) then {
                _items pushBack (_x select 5 select 0);
            };
            _items pushBack (_x select 6);
        } forEach weaponsItemsCargo (_x select 1);
        {
            _backpacks pushBack (_x call BIS_fnc_basicBackpack);
        } forEach backpackCargo (_x select 1);
    } forEach everyContainer _container;
};

// Filter empty items out to reduce write time.
_items = _items select {_x != ""};

[_items, _backpacks select {_x != ""}, _ammo]
