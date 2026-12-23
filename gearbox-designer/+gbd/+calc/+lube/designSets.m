function [sets, parts] = designSets(res, which)
%DESIGNSETS The input set of the lubrication calculator from a design.
%   sets = gbd.calc.lube.designSets(res) is one set, the whole design at its maximum
%   continuous power, with the fields label_tr, label_en, values and entry (the trace entry
%   of each value). Its value is the table lube_heat of the heat items, from
%   gbd.calc.efficiency.designLosses with its default operating point:
%     - a mesh is one row with its count. The ring meshes of a planetary stage go with its
%       sun meshes, one pair of jets per planet: they run on the oil thrown out of those
%       and of the planet bearings (the earlier project, calc/lubrication/lb_flows.m);
%     - the windage of a gear goes with the mesh of its stage, whose jets carry it away;
%     - a bearing is one row with its count; an item with a field Q_min gives it as the
%       smallest flow of each [L/min] (a plain bearing, whose flow its heat does not set);
%     - any other heat is a row without a jet.
%   [sets, parts] = gbd.calc.lube.designSets(res) also gives the part each row stands for: its
%   key in gbd.arch.parts, that of the sun mesh for a planetary stage; {} without a design.
%   The heat of the rows adds up to Q_oil of the design. With plain planet bearings the set
%   also gives Tin_C, the oil inlet temperature they were sized with
%   (gbd.arch.stage.plainOptions): one temperature for the design; with rollers the page
%   keeps its own. An empty result or a run without a
%   design gives a 0x0 array with these fields.
%   gbd.calc.lube.designSets(res, 'all') has those of the accessory gearbox (res.agb) behind them.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
parts = {};
D = gbd.calc.efficiency.designLosses(res);
if ~any(strcmp({D.items.kind}, 'mesh'))
    return
end
rows = zeros(0, 4);
meshPart = {};                                  % the mesh of each row, '' for the others
for t = D.items
    k = [];
    part = '';
    if any(strcmp(t.kind, {'mesh', 'windage'}))
        part = regexprep(t.part, '_pr$', '_sp');
        k = find(strcmp(meshPart, part) | strcmp(meshPart, [part '_sp']), 1);
    end
    if ~isempty(k)
        rows(k, 2) = rows(k, 2) + t.P;
        continue
    end
    least = 0;
    if isfield(t, 'Q_min') && ~isempty(t.Q_min)
        least = t.Q_min;
    end
    code = 5;
    if strcmp(t.kind, 'mesh')
        code = 1;
    elseif strcmp(t.kind, 'bearing')
        code = 3;
    end
    if code ~= 1
        part = '';
    end
    rows(end + 1, :) = [code, t.P, t.count, least]; %#ok<AGROW>
    parts{end + 1} = regexprep(t.part, '_pr$', '_sp'); %#ok<AGROW>
    meshPart{end + 1} = part; %#ok<AGROW>
end
S = gbd.calc.lube.spec();
heat = S.inputs(strcmp({S.inputs.id}, 'lube_heat')).default;
heat = heat(ones(size(rows, 1), 1), :);
heat{:, :} = rows;
values = struct('lube_heat', heat);
entry = struct('lube_heat', 'stage1');
P = gbd.arch.parts(res);
k = find(strcmp({P.planetary.bearing}, 'plain'), 1);
if ~isempty(k)
    values.Tin_C = gbd.arch.stage.plainOptions(P.planetary(k).in).T_en;
    entry.Tin_C = 'layout.bearings';
end
label = gbd.calc.shared.say('lube_set_label', res.arch);
sets(1) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', values, 'entry', entry);
if nargin > 1 && strcmp(which, 'all') && isfield(res, 'agb') && ~isempty(res.agb) && res.agb.found
    sets(2) = ofBox(res.agb.losses.items, S.inputs(strcmp({S.inputs.id}, 'lube_heat')).default);
end
end

function s = ofBox(items, blank)
% The heat of the accessory gearbox: a row for each mesh, with the windage of the gear driven in
% it, and one for the bearings of each shaft (gbd.agb.losses). The windage of a drive gear goes
% with the first mesh.
rows = zeros(0, 4);
of = {};                                    % the shaft whose gear makes the heat of a row
for t = items
    k = [];
    if strcmp(t.kind, 'windage')
        k = [find(strcmp(of, t.name), 1), find(~cellfun(@isempty, of), 1)];
        k = k(1:min(1, end));
    end
    if ~isempty(k)
        rows(k, 2) = rows(k, 2) + t.P;
        continue
    end
    code = struct('mesh', 1, 'bearing', 3, 'windage', 5).(t.kind);
    rows(end + 1, :) = [code, t.P, 1, 0]; %#ok<AGROW>
    of{end + 1} = ''; %#ok<AGROW>
    if code == 1
        of{end} = t.name;
    end
end
heat = blank(ones(size(rows, 1), 1), :);
heat{:, :} = rows;
label = gbd.calc.shared.say('calc_part_agb_heat');
s = struct('label_tr', label{1}, 'label_en', label{2}, 'values', struct('lube_heat', heat), ...
    'entry', struct('lube_heat', 'agb.mass'));
end
