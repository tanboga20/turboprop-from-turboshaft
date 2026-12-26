function sets = designSets(res, dry)
%DESIGNSETS The input set of the special cases page from a design.
%   sets = gbd.calc.special.designSets(res) is one set, the whole gearbox of the design res, with
%   the fields
%     label_tr, label_en   its label with the arrangement
%     values               the inputs of gbd.calc.special.spec the design gives
%     entry                the trace entry of the values that have one, by input id
%   sets = gbd.calc.special.designSets(res, false) leaves the thermal network out, which takes a
%   second or two: the tables of the run without oil are then empty and it is not evaluated.
%   The tables (gbd.calc.special.readParts), all at the take-off torque and the rated speed:
%     teeth      the static ratings the design stored for each mesh, taken from K_over to once the
%                torque; the load cycles of a flank: once per turn against each gear it meets, the
%                sun and the ring N times, the pinion and the last gear of M3 twice (two paths);
%                how hot the teeth are from gbd.calc.thermal.designTeeth, the flash temperature dT_K
%                from gbd.therm.flash
%     shafting   the shafts with their steady loads: gear forces follow the torque, weight, 1P
%                moment and thrust of the propeller, in level flight, do not. Where the propeller
%                shaft also carries a gear (M0, M3), the larger moment of the two places
%                gbd.arch.layout.gearPropShaft looks at, at the gear and at the outer bearing
%     carriers   the carrier of the CAD part plan with its pins and posts, the steels of
%                gbd.prod.defaultGrade
%     rotors     gears and carriers of the plan that turn, at their tip circles
%     rollers    planet bearings as sized; the bearings of the shafts with the static load rating
%                the design asks of them (s0_min times the static load at the limit load), as no
%                bearing is chosen yet; on the propeller shaft P_0 is that of level flight
%     joints     the flange of the housing (gbd.calc.bolt.designSets), and that of the propeller as
%                the plan has it (gbd.cad.plan.propFlange): its dowels carry the torque, its bolts
%                the thrust, weight and 1P moment of level flight. Where the plan has no bolt
%                pattern there is no row for it: nothing is known that could be judged
%   The steel of the gears is that of the catalogue (gbd.prod.defaultGrade), its softening that of
%   gbd.calc.special.hotSteel: Pyrowear 53 its own, any other that of a low alloy steel.
%   The overspeed is the input of the project; the overtorque is its transient torque. The torque
%   after the loss of oil and the minutes wanted are not known: the page keeps its own.
%   An empty result or a run without a design gives a 0x0 array with these fields.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
A = gbd.arch.parts(res);
if isempty(A.arch)
    return
end
in = res.R.in;
P = gbd.calc.shared.designPlan(res);
film = gbd.calc.film.designSets(res);
hot = gbd.calc.thermal.designTeeth(res);
stageOf = @(key) find(strcmp({A.planetary.key}, extractBefore([key '_'], '_')), 1);

% ---- the teeth
teeth = cell(0, numel(pageTable('teeth')));
for k = 1:numel(A.meshes)
    m = A.meshes(k);
    rs = m.ref.rs;
    g = gbd.calc.film.meshOf(film(k).values);
    dT = gbd.therm.flash(g, g.T1, g.n1, g.Ra, gbd.calc.shared.oil(char(film(k).values.film_oil), film(k).values.Tb_C).eta).T;
    stage = stageOf(m.key);
    turns = [m.n1, m.n1 * m.z1 / m.z2];     % of gear 1 and 2, relative to the carrier
    names = {'pinion', 'gear'};
    if strcmp(res.arch, 'M3')               % two idlers: the first pinion and the last gear meet both
        turns(1 + strcmp(m.key, 'stage2')) = 2 * turns(1 + strcmp(m.key, 'stage2'));
    end
    if ~isempty(stage)
        s = A.planetary(stage);
        names = {'planet', 'sun'};
        if m.internal
            names{2} = 'ring';
            turns(2) = turns(2) * s.N;
        elseif s.zs <= s.zp
            names = {'sun', 'planet'};
            turns(1) = turns(1) * s.N;
        else
            turns(2) = turns(2) * s.N;
        end
    end
    f = m.f_st;
    Z = [f.ZNT, fieldOr(f, 'ZNT2', f.ZNT)];
    Y = [f.YNT, fieldOr(f, 'YNT2', f.YNT)];
    for g = 1:2
        teeth(end + 1, :) = {[m.key '_' names{g}], round(rs.(sprintf('S_H%d', g)) * sqrt(m.K_st), 4), ...
            round(rs.(sprintf('S_F%d', g)) * m.K_st, 4), Z(g), Y(g), round(turns(g), 1), ...
            round(hot(k).mid - hot(k).T_in, 1), round(hot(k).worst - hot(k).T_in, 1), round(dT, 2), ...
            max([stage, 0])}; %#ok<AGROW>
    end
end

% ---- the shafts
shafting = cell(0, numel(pageTable('shafting')));
prop = res.R.best.prop;
for s = A.shafts
    [M_T, M_0, F_T, F_0] = deal(s.M_alt, 0, s.F_a, 0);
    if strcmp(s.key, 'prop')
        [M_T, F_T, M_0, F_0] = deal(0, 0, gbd.arch.layout.propMoments(in), in.thrust);
        if isfield(prop, 'gear')
            F_T = prop.gear.Fa;
            if 2 * hypot(prop.gear.M1, prop.gear.M2) > M_0 / 2      % at the torque of the fault the gear's place is worse
                [M_T, M_0] = deal(hypot(prop.gear.M1, prop.gear.M2), M_0 / 2);
            end
        end
    end
    shafting(end + 1, :) = [{['shaft_' s.key]}, num2cell(round([s.d_o, s.d_i, s.T, M_T, M_0, F_T, F_0, ...
        in.shaft_sy, in.shaft_su], 3))]; %#ok<AGROW>
end

% ---- the carriers, what turns, the planet bearings
carriers = cell(0, numel(pageTable('carriers')));
rollers = cell(0, numel(pageTable('rollers')));
plan = P.parts(strcmp({P.parts.kind}, 'carrier'));
for k = 1:numel(A.planetary)
    q = A.planetary(k);
    tag = '';
    if numel(A.planetary) > 1
        tag = sprintf('%d', k);
    end
    p = plan(k);
    v = cell2struct({p.params.value}, matlab.lang.makeValidName({p.params.name}), 2);
    pin = P.parts(startsWith({P.parts.id}, 'planet_pin'));
    b = cell2struct({pin(k).params.value}, matlab.lang.makeValidName({pin(k).params.name}), 2);
    [Re, Rm] = strength(p);
    m = q.ref.m_planet;                     % with the rollers, where there are any
    if isfield(q.ref.brg, 'F_c')
        m = q.ref.brg.F_c / (v.pin_circle_d / 2000 * (q.ref.n_c * pi / 30)^2);
    end
    carriers(end + 1, :) = [{['carrier' tag]}, num2cell(round([q.N, v.pin_circle_d / 2, q.Ts * (1 + q.zr / q.zs), ...
        q.Kgam, v.d_pin, b.bore, v.plate_gap, q.b, fieldOr(v, 'post_w', 0), fieldOr(v, 'post_t', 0), v.plate_t, ...
        v.plate_d / 2, max(v.d_sun_bore, v.d_hub) / 2, m, q.ref.n_c, Re, Rm], 4))]; %#ok<AGROW>
    if strcmp(q.bearing, 'roller')
        rollers(end + 1, :) = [{['planet_rollers' tag]}, num2cell(round([q.ref.brg.C0, q.ref.brg.F_gear, 0, q.ref.brg.F_c, abs(q.ref.n_p_rel)], 1)), ...
            {k}]; %#ok<AGROW>
    end
end
rotors = cell(0, numel(pageTable('rotors')));
for p = P.parts(strcmp({P.parts.kind}, 'gear'))
    n = speedOf(p, A, res);
    if isfinite(n)
        rotors(end + 1, :) = {p.id, round(tipOf(p) / 2, 2), round(n, 1), strength(p)}; %#ok<AGROW>
    end
end

% ---- the bearings of the shafts
gear = [0, 0];                              % what a gear on the propeller shaft adds: across, along
if isfield(prop, 'gear')
    gear = [hypot(prop.gear.R1, prop.gear.R2), prop.gear.Fa];
end
for b = A.bearings
    load = round([b.P0 / in.K_over, 0], 1);
    C0 = max(b.ref.C0_req, in.s0_min * in.K_over * load(1));    % or the rounded load would refuse it
    switch b.key                            % on the propeller shaft: the gear, and level flight
        case 'prop_QJ'
            [load, C0] = deal([gear(2), in.thrust], b.ref.C0_req);
        case 'prop_roller_out'
            [load, C0] = deal([gear(1), prop.R_out_1 - gear(1)], b.ref.C0_req);
        case 'prop_roller_in'
            [load, C0] = deal([gear(1), prop.R_in_1 - gear(1)], b.ref.C0_req);
    end
    if b.ref.C0_req > 0                     % straight teeth leave a ball bearing without a load
        % whole newtons, and no less than the load asks for once that is rounded to 0.1 N
        rollers(end + 1, :) = [{['brg_' b.key]}, num2cell([ceil(b.ref.C0_req + 0.5), round([load, 0, b.n], 1)]), {0}]; %#ok<AGROW>
    end
end

% ---- the flanges
joints = cell(0, numel(pageTable('joints')));
sets_b = gbd.calc.bolt.designSets(res);
page = gbd.calc.defaults(gbd.calc.bolt.spec());
[threads, ~, classes] = gbd.calc.bolt.tables();
F = P.layout.prop_flange;
for k = 1:numel(sets_b)
    v = sets_b(k).values;
    h = threads(threads.size == extractBefore([v.thread ' '], ' '), :);
    t = gbd.calc.bolt.thread(h.d, h.P);
    c = classes(classes.class == fieldOr(v, 'strength_class', page.strength_class) & h.d > classes.d_lo & h.d <= classes.d_hi, :);
    row = {'joint_housing', v.nb, t.As, v.Dt_mm, v.Tf_Nm / in.K_over, v.FA_N, c.Rp02(1), c.Rm(1)};
    if k == 2
        if isempty(F.holes)
            continue
        end
        % the bolts are sized for the propeller in its hardest turn; the lever of its weight is in that load
        lever = ((v.FA_N - in.thrust / v.nb) * v.nb * v.Dt_mm / 4000 - gbd.arch.layout.limitMoment(in)) / ...
             (in.nz_gyro * in.m_prop * in.g);
        level = 4000 * (in.M_1P + in.m_prop * in.g * lever) / (v.nb * v.Dt_mm) + in.thrust / v.nb;
        row([1 5 6]) = {'joint_prop', in.T_prop, level};
        if F.dowels > 0                     % they carry the torque; a pattern without them leaves it to the bolts
            row{5} = 0;
            joints(end + 1, :) = {'dowels_prop', F.dowels, pi / 4 * F.d_dowel^2, F.circle, in.T_prop, 0, ...
                in.shaft_sy, in.shaft_su}; %#ok<AGROW>
        end
    end
    joints(end + 1, :) = row; %#ok<AGROW>
end
joints(:, 2:end) = num2cell(round(cell2mat(joints(:, 2:end)), 3));

[~, oil, T_in] = gbd.calc.film.oilMean(res);
list = {
    'kover',        in.K_over,                          'derived.torque'
    'Thot_C',       round(T_in, 1),                     ''
    'SHmin',        in.SH_min,                          ''
    'SFmin',        in.SF_min,                          ''
    's0min',        in.s0_min,                          ''
    'nover_pct',    100 * in.overspeed,                 ''
    'special_oil',  oil,                                ''
    'teeth',        pageTable('teeth', teeth),          'stage1'
    'shafting',     pageTable('shafting', shafting),    'layout.shafts'
    'carriers',     pageTable('carriers', carriers),    ''
    'rotors',       pageTable('rotors', rotors),        ''
    'rollers',      pageTable('rollers', rollers),      'layout.bearings'
    'joints',       pageTable('joints', joints),        ''};
if nargin < 2 || dry
    s = gbd.calc.thermal.designSets(res);
    v = s.values;
    more = {'nodes', 'links', 'oilways', 'pairs', 'bearings'};
    % the forces of the gears on the bearings of the shafts follow the torque, also where the design
    % knows one power only and cannot see it; the weight of the propeller on its rollers does not
    turn = startsWith(v.nodes.part, 'brg_') & ~startsWith(v.nodes.part, 'brg_prop_roller') & v.nodes.Qfix_W > 0;
    v.nodes.Qload_W(turn) = hypot(v.nodes.Qload_W(turn), v.nodes.Qfix_W(turn));
    v.nodes.Qfix_W(turn) = 0;
    list = [list; [more.', cellfun(@(id) v.(id), more.', 'UniformOutput', false), repmat({''}, numel(more), 1)]];
    for id = [{'Tin_C', 'Tair_C', 'Tref_C', 'top_pct', 'liner_mm', 'liner_pm'}, gbd.calc.thermal.metals('names')]
        if isfield(v, id{1})
            list(end + 1, :) = {id{1}, v.(id{1}), ''}; %#ok<AGROW>
        end
    end
    list(end + 1, :) = {'brg_class', 'C4', ''};
else                                        % not the tables of the page's example
    d = gbd.calc.defaults(gbd.calc.special.spec());
    for id = {'nodes', 'links', 'oilways', 'pairs', 'bearings'}
        list(end + 1, :) = {id{1}, d.(id{1})([], :), ''}; %#ok<AGROW>
    end
end
gear = P.parts(find(strcmp({P.parts.kind}, 'gear'), 1));
steel = 'c9310';
id = gear.grade;
if isempty(id)
    id = gbd.prod.defaultGrade(gear);
end
if strcmp(id, 'P53')
    steel = 'p53';
end
g = gbd.prod.grade(id);
list(end + 1, :) = {'tooth_steel', steel, ''};
if isfinite(g.case_HRC_lo)
    list(end + 1, :) = {'gear_HRC', g.case_HRC_lo, ''};
end
traced = ~cellfun(@isempty, list(:, 3));
label = gbd.calc.shared.say('special_set_label', A.arch);
sets(1) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', cell2struct(list(:, 2), list(:, 1), 1), ...
    'entry', cell2struct(list(traced, 3), list(traced, 1), 1));
end

function n = speedOf(p, A, res)
% The speed of a gear of the plan [rpm]; NaN for one that stands still. A planet turns about its own
% axis: relative to the carrier and against the carrier's turn, taken with the larger of the two.
n = NaN;
for k = 1:numel(A.planetary)
    q = A.planetary(k);
    number = str2double(p.id(end));         % the stage in the name, NaN for the only one
    if ~isnan(number) && number ~= k
        continue
    end
    if startsWith(p.id, 'sun') && p.gear.z == q.zs && abs(p.gear.mn - q.m) < 1e-9
        n = q.ns;
    elseif startsWith(p.id, 'planet') && p.gear.z == q.zp && abs(p.gear.mn - q.m) < 1e-9
        n = q.ref.n_p_rel;
    end
end
if ~isnan(n)
    return
end
for m = A.meshes(~startsWith({A.meshes.tag}, {'sp', 'pr'}))
    if abs(p.gear.mn - m.mn) < 1e-9
        if p.gear.z == m.z1
            n = m.n1;
        elseif p.gear.z == m.z2
            n = m.n1 * m.z1 / m.z2;
        end
    end
end
if isnan(n) && isfield(res.R.in, 'n_PT')
    n = res.R.in.n_PT;                      % a gear the ratings do not name: the fastest speed
end
end

function d = tipOf(p)
% The tip circle of a gear of the plan [mm].
d = p.gear.da;
end

function [Re, Rm] = strength(p)
% The yield and tensile strength of the steel of a part: the core of a carburized one [MPa].
id = p.grade;
if isempty(id)
    id = gbd.prod.defaultGrade(p);
end
g = gbd.prod.grade(id);
[Re, Rm] = deal(g.Rp02_MPa, g.Rm_MPa);
end

function x = fieldOr(s, name, fallback)
x = fallback;
if isfield(s, name)
    x = s.(name);
end
end
