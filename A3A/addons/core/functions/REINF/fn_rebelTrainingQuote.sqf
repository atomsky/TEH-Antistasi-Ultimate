private _cap = 40;
private _price = if (skillFIA < _cap) then { 1000 + 1.5 * (skillFIA * 750) } else { 0 };
private _credits = missionNamespace getVariable ["TEH_trainingCredits", 0];

[_price, (_price - _credits) max 0, _cap]
