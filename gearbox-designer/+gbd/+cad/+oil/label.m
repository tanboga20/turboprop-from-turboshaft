function t = label(key)
%LABEL The name of a mesh or a bearing that needs oil, in both languages.
%   t = gbd.cad.oil.label(key) is {tr, en} for a key of gbd.arch.parts: 'stage1' a mesh of
%   gears on standing axes or the planet bearings of a stage, 'stage1_sp' and 'stage1_pr' the
%   meshes of the sun and of the ring, 'inp_roller', 'mid_QJ', 'prop_roller_in' and their like
%   the bearings of a shaft, 'coupling' the splines of the coupling to the propeller shaft.
%   gbd.cad.oil.label('stage1_brg') names the planet bearings.

t = regexp(key, '^stage(\d)(_sp|_pr|_brg)?$', 'tokens', 'once');
if ~isempty(t)
    names = {'mesh', 'sun', 'ring', 'pins'};
    k = 1;
    if ~isempty(t{2})
        k = 1 + find(strcmp(t{2}, {'_sp', '_pr', '_brg'}));
    end
    t = gbd.calc.shared.say(['cadoil_part_' names{k}], str2double(t{1}));
    return
end
if strcmp(key, 'coupling')
    t = gbd.calc.shared.say('cadoil_part_coupling');
    return
end
t = regexp(key, '^([a-z]+)_(roller|QJ)(_in|_out)?$', 'tokens', 'once');
place = '';
if strcmp(t{1}, 'prop') && strcmp(t{2}, 'roller')
    place = t{3};
end
t = gbd.calc.shared.say(['cadoil_part_' lower(t{2}) place], gbd.calc.shared.say(['cadoil_shaft_' t{1}]));
end
