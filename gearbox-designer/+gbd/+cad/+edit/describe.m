function d = describe(E, I)
%DESCRIBE An item in words, for the list of the part editor and its drawing.
%   d = gbd.cad.edit.describe(E, I) has name, place and size, each {tr, en}: 'Segman kanalı
%   12', 'Kademe 3, 12 mm içeride', 'Ø47 × 2,15 mm'. A size not given reads '?'.

d.name = gbd.cad.edit.itemName(I);
say = @gbd.calc.shared.say;
d.place = {'', ''};
host = E.items(strcmp({E.items.id}, I.on));
if ~isempty(host)
    d.place = gbd.cad.edit.itemName(host);
    if any(strcmp(I.side, {'start', 'end'}))
        d.place = say(['cadedit_at_' I.side], d.place);
    elseif strcmp(E.body, 'shaft')
        d.place = say('cadedit_at', d.place, given(I.z));
    end
elseif any(strcmp(I.side, {'start', 'end'}))
    d.place = say(['cadedit_part_' I.side]);
end
key = ['cadedit_size_' I.type];
sizes = {I.d, I.L};
switch I.type
    case 'bore'
        sizes = {I.d};
    case 'chamfer'
        sizes = {I.c};
    case 'fillet'
        sizes = {I.r};
    case 'relief'
        sizes = {I.p, I.d, I.L};
    case 'keyway'
        sizes = {I.b, I.t, I.L};
        if strcmp(E.body, 'disc')
            key = 'cadedit_size_hub_keyway';
            sizes = {I.b, I.t};
        end
    case 'cross_hole'
        sizes = {I.d, I.n};
    case 'centre_hole'
        sizes = {I.d, I.d2, I.t};
    case 'spline'
        sizes = {I.m, I.n, I.L};
    case {'rim', 'web'}
        sizes = {I.t};
    case 'holes'
        sizes = {I.n, I.d, I.d2};
end
sizes = cellfun(@given, sizes, 'UniformOutput', false);
d.size = say(key, sizes{:});
end

function v = given(v)
if ~(isscalar(v) && isfinite(v))
    v = '?';
end
end
