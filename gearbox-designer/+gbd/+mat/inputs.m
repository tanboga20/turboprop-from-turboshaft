function P = inputs()
%INPUTS The inputs that choose the materials of the main parts.
%   P = gbd.mat.inputs() is a struct array, one element for each input:
%     id          the input ('mat_gear', 'mat_ring', 'mat_pin', 'mat_shaft', 'mat_carrier',
%                 'mat_housing', 'mat_race')
%     part        the component of gbd.mat.data('components') it chooses for
%     label_tr/en its name
%     grades      the grades one may choose, 1xn cellstr: those of gbd.mat.data('uses') whose values
%                 the calculation of the part needs are known (gbd.mat.missing)
%     values      the values of the input: 'auto', and a word for each of these grades. It is
%                 the id of the grade with an underscore for a dash (18CrNiMo7_6)

persistent kept of
[U, stamp] = gbd.mat.data('uses');
if ~isempty(kept) && strcmp(of, stamp)
    P = kept;
    return
end
T = {
    'gear',    'Dişlilerin malzemesi',           'Material of the gears'
    'ring',    'Halka dişlinin malzemesi',       'Material of the ring gear'
    'pin',     'Planet pimlerinin malzemesi',    'Material of the planet pins'
    'shaft',   'Millerin malzemesi',             'Material of the shafts'
    'carrier', 'Planet taşıyıcının malzemesi',   'Material of the planet carrier'
    'housing', 'Gövdenin malzemesi',             'Material of the housing'
    'race',    'Rulmanların malzemesi',          'Material of the bearings'};
P = struct('id', strcat('mat_', T(:, 1)), 'part', T(:, 1), 'label_tr', T(:, 2), 'label_en', T(:, 3), ...
    'grades', {{}}, 'values', {{}}).';
for k = 1:numel(P)
    ids = reshape(cellstr(U.grade(U.component == P(k).part)), 1, []);
    P(k).grades = ids(cellfun(@(id) isempty(gbd.mat.missing(P(k).part, id)), ids));
    P(k).values = [{'auto'}, strrep(P(k).grades, '-', '_')];
end
[kept, of] = deal(P, stamp);
end
