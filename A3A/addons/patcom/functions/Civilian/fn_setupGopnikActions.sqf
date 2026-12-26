// Client-local greeting for the town gang.
params ["_unit"];

if (!hasInterface || {isNull _unit}) exitWith {};

_unit addAction [
    localize "STR_TEH_GOPNIK_ACTION_HELLO",
    {
        params ["_target", "_caller"];

        private _captiveLines = [
            "(Angry Russian) Иди отсюда, пока по шее не получил.",
            "(Angry Russian) Слышь, гражданский, проходи мимо.",
            "(Angry Russian) Чё смотришь? Дорогу забыл?",
            "(Angry Russian) Вали по-тихому, пока настроение нормальное.",
            "(Angry Russian) Не стой рядом. У нас тут культурный отдых.",
            "(Angry Russian) Тебе тут не рады, понял?",
            "(Angry Russian) Давай ногами работай, пока целый.",
            "(Angry Russian) Проходи, мужик. Просто проходи.",
            "(Angry Russian) Не отсвечивай, и всё будет ровно.",
            "(Angry Russian) Ты нас не видел, мы тебя не трогали."
        ];

        private _armedLines = [
            "(Cautious Russian) Слышь, давай без беспредела.",
            "(Cautious Russian) Спокойно, командир. Мы тут просто стоим.",
            "(Cautious Russian) Без резких движений, понял?",
            "(Cautious Russian) Давай разойдёмся красиво.",
            "(Cautious Russian) Тихо-тихо, герой местный.",
            "(Cautious Russian) Не начинай, и мы не начнём.",
            "(Cautious Russian) Держи дистанцию, военный.",
            "(Cautious Russian) У нас тут свои дела, у тебя свои."
        ];

        private _lines = if (captive _caller) then {
            _captiveLines
        } else {
            _armedLines
        };

        [_target, selectRandom _lines] remoteExec ["globalChat", _caller];
        systemChat localize "STR_TEH_GOPNIK_HOSTILE_MESSAGE";

        true
    },
    nil,
    1.5,
    true,
    true,
    "",
    "alive _target && alive _this && {_this distance _target < 3} && {!(_target getVariable ['TEH_GopnikActivated', false])}",
    3,
    false,
    "",
    ""
];
