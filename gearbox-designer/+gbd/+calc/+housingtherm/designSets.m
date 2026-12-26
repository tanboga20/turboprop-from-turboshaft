function sets = designSets(res)
%DESIGNSETS The input set of the page on the thermal deformation of the housing, from a design.
%   sets = gbd.calc.housingtherm.designSets(res) is one set for the housing of the design res at
%   the maximum continuous power, with the fields
%     label_tr, label_en   its label with the arrangement
%     values               the inputs of gbd.calc.housingtherm.spec the design gives: the housing
%                          with the thickness of each wall and its ribs, its seats and the
%                          meshes of gbd.calc.housingfea.designSets, with the K_Hβ that uses up what the
%                          rating of the teeth has left (gbd.calc.housingfea.allowedK); the heat
%                          that enters each seat, the oil mist and the air from the thermal
%                          network of the design (gbd.therm.designNetwork)
%     entry                the trace entry of each value that the trace holds, by input id
%   The heat of a seat is that of the bearing in it. Of the two alike idler shafts of M3 each
%   seat has half. A ring gear gives its heat to its wall through its seat.
%   An empty result or a run without a design gives a 0x0 array with these fields.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
base = gbd.calc.housingfea.designSets(res);
if isempty(base)
    return
end
v = base(1).values;                         % its page has the seats of the plan of the design
B = gbd.therm.bodies(res, gbd.cad.partPlan(res));
[~, info] = gbd.therm.designNetwork(res, B, struct());
flow = info.solution.flow;
from = {flow.from};
to = {flow.to};
W = [flow.W];
into = @(a, b) sum(W(strcmp(from, a) & strcmp(to, b))) - sum(W(strcmp(from, b) & strcmp(to, a)));

s = v.seats(~cellfun(@isempty, v.seats.part), :);
Q = zeros(height(s), 1);
shaft = struct('input', 'pinion', 'mid', 'mid', 'idler_r', 'idler', 'idler_l', 'idler', 'prop', 'prop');
for k = 1:height(s)
    part = s.part{k};
    if strcmp(s.role{k}, 'ring')
        g = B.gear(strcmp({B.gear.role}, 'ring'));
        g = g(min(sscanf(part, 'ring%d'), end));
        Q(k) = into(g.body, g.seat);
    elseif any(strcmp(s.role{k}, {'roller', 'qj'}))
        name = ['brg_' shaft.(part) '_' s.role{k}];
        if strcmp(s.role{k}, 'roller')
            own = s.z0_mm(strcmp(s.part, part) & strcmp(s.role, 'roller'));
            ends = {'_rear', '_front'};
            if strcmp(part, 'prop')
                ends = {'_in', '_out'};
            end
            name = [name, ends{1 + (s.z0_mm(k) > min(own))}]; %#ok<AGROW>
        end
        b = B.bearing(strcmp({B.bearing.id}, name));
        Q(k) = into([name '.outer'], regexprep(name, '^brg_', 'boss_')) / b.count;
    end
end
rows = [table2cell(s(:, {'part', 'role', 'x_mm', 'y_mm', 'D_mm', 'B_mm', 'z0_mm'})), num2cell(round(Q, 2))];
r = info.solution;
at = @(id) r.T(strcmp(r.id, id));
cast = gbd.mat.physics(res.R.in, 'housing');
% what the rating of the teeth has left is there for the tilt, and no fixed factor
M = v.meshes;
M.KHb = gbd.calc.housingfea.allowedK(M.KHb, M.SH, M.SF, v.SH_min, v.SF_min);

list = {
    'outline',  v.outline,                              'mass'
    'L_mm',     v.L_mm,                                 ''
    'nose_mm',  v.nose_mm,                              ''
    'back_mm',  v.back_mm,                              ''
    'nose_d_mm', v.nose_d_mm,                           ''
    'joint_mm', v.joint_mm,                             ''
    'plate_mm', v.plate_mm,                             ''
    'wall_mm',  v.wall_mm,                              'mass'
    'wall_rear_mm',  v.wall_rear_mm,                    ''
    'wall_front_mm', v.wall_front_mm,                   ''
    'wall_nose_mm',  v.wall_nose_mm,                    ''
    'wall_tip_mm',   v.wall_tip_mm,                     ''
    'wall_hub_mm',   v.wall_hub_mm,                     ''
    'joint_thread',  v.joint_thread,                    ''
    'rib_n',    v.rib_n,                                ''
    'rib_t_mm', v.rib_t_mm,                             ''
    'rib_L_mm', v.rib_L_mm,                             ''
    'walls',    v.walls,                                ''
    'seats',    seatTable(rows, size(rows, 1) + 2),     'layout.bearings'
    'Tin_C',    round(at('mist'), 1),                   ''
    'Tair_C',   round(at('air'), 1),                    ''
    'k_WmK',    cast.k,                                 ''
    'alpha_1K', cast.alpha,                             ''
    'E_MPa',    cast.E,                                 ''
    'nu',       cast.nu,                                ''
    'sigma_MPa', cast.limit,                            ''
    'meshes',   M,                                      ''};
traced = ~cellfun(@isempty, list(:, 3));
A = gbd.arch.parts(res);
label = gbd.calc.shared.say('housingtherm_set_label', A.arch);
sets(1) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', cell2struct(list(:, 2), list(:, 1), 1), ...
    'entry', cell2struct(list(traced, 3), list(traced, 1), 1));
end
