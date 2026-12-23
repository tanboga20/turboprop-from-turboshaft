function [x, C] = housingRows(C)
%HOUSINGROWS What the finite elements of the housing say beyond the checks of their page.
%   [x, C] = gbd.audit.housingRows(C) for the context C of gbd.audit.sources reads the
%   calculations of the housing page (C.runs.advanced_housingfea) and gives the checks
%   (gbd.audit.result, tool 'design.audit')
%     housing_ultimate   per load case at the limit load: R_m/(C_f 1.5 σ_v), at least 1. The
%                        stress grows with the load, so that no other calculation is needed. R_m
%                        is that of the casting alloy (gbd.prod.grade), C_f and σ_v those of the
%                        page
%     teeth_tilted       per mesh at the design torque: the least of S_H/S_H,min and
%                        S_F/S_F,min, at least 1, when the tilt of the housing adds its own part
%                        to the load distribution factor of the sizing, K = K_Hβ + K_tilt - 1. The
%                        flank falls with 1/sqrt(K), the root with 1/K, which is no better than it
%                        is, as K_Fβ grows no faster than K_Hβ (ISO 6336-1). Without crown or
%                        correction of the teeth
%     mesh_frequencies   the distance of the mesh frequencies from the natural frequencies that
%                        were calculated, a value without a limit
%   Once the housing page has its own check of the teeth ('teeth'), that one counts and
%   teeth_tilted is left out. Until then the mesh of sun and planets is not evaluated: the page
%   does not calculate its tilt.
%   And into C.more go the slopes and the load distribution factors (A.slopes and A.K of
%   gbd.audit.run). Without that calculation but with C.slopes, the slopes of another design of
%   the same arrangement, teeth_tilted is an estimate from them: a slope over the width of the
%   teeth of this design, with the correction of the teeth the housing page counts on.

ULTIMATE = 1.5;                                 % 14 CFR 25.303
say = @gbd.calc.shared.say;
x = gbd.audit.result();
slopes = struct('name_tr', {}, 'name_en', {}, 'a', {}, 'b', {}, 'theta', {}, 'width', {});
K = struct('name_tr', {}, 'name_en', {}, 'assumed', {}, 'K', {}, 'SH', {}, 'SF', {});
P = gbd.arch.parts(C.res);
if ~isfield(C.runs, 'advanced_housingfea')
    if strcmp(C.tier, 'fast') && ~isempty(C.slopes)
        x = estimates(C, P);
    end
    return
end

alloy = gbd.prod.grade('A357');
first = C.runs.advanced_housingfea(1);
page = any(strcmp({first.out.checks.id}, 'teeth'));
if ~page
    for q = reshape(P.planetary, 1, [])
        c = gbd.calc.check('teeth_tilted', say('audit_check_teeth_tilted'), 'not_evaluated', NaN, 1, '–', say('audit_reason_sun_mesh'));
        y = own(first.set, 'rated', c);
        [y.part_tr, y.part_en] = deal(q.label_tr, q.label_en);
        x = [x, y]; %#ok<AGROW>
    end
end
for r = C.runs.advanced_housingfea
    limit = mod(r.set.k, 2) == 0;                   % the sets stand in pairs: design torque, limit load
    at = @(id) r.out.rows(strcmp({r.out.rows.id}, id));
    if limit
        sigma = valueOf(at('sigma'));
        c = gbd.calc.shared.limitCheck('housing_ultimate', say('audit_check_housing_ultimate'), ...
            alloy.Rm_MPa / (r.in.Cf * ULTIMATE * sigma), 1, '–', 'min', missingWhy(r.out));
        x = [x, own(r.set, 'limit', c)]; %#ok<AGROW>
        continue
    end
    M = r.in.meshes(~cellfun(@isempty, r.in.meshes.a), :);
    for j = 1:height(M)
        f = at(sprintf('f%d', j));
        k = valueOf(at(sprintf('KHb%d', j)));
        m = meshOf(P, M.a{j}, M.b{j});
        if isempty(f) || isnan(k) || isempty(m)
            if page
                continue
            end
            c = gbd.calc.check('teeth_tilted', say('audit_check_teeth_tilted'), 'not_evaluated', NaN, 1, '–', missingWhy(r.out));
            x = [x, own(r.set, 'rated', c)]; %#ok<AGROW>
            continue
        end
        name = pairName(m);
        [score, why, S] = left(m, k, name);
        c = gbd.calc.shared.limitCheck('teeth_tilted', say('audit_check_teeth_tilted'), score, 1, '–', 'min', missingWhy(r.out));
        if ~strcmp(c.state, 'not_evaluated')
            [c.reason_tr, c.reason_en] = deal(why{:});
        end
        y = own(r.set, 'rated', c);
        [y.part_tr, y.part_en] = deal(name{:});
        if ~page
            x = [x, y]; %#ok<AGROW>
        end
        s = struct('name_tr', name{1}, 'name_en', name{2}, 'a', M.a{j}, 'b', M.b{j}, ...
            'theta', abs(f.value) / 1000 / M.b_mm(j), 'width', M.b_mm(j));
        q = struct('name_tr', name{1}, 'name_en', name{2}, 'assumed', M.KHb(j), 'K', M.KHb(j) + k - 1, ...
            'SH', S(1), 'SF', S(2));
        % the worse of the two senses of the propeller's moment
        i = find(strcmp({slopes.a}, s.a) & strcmp({slopes.b}, s.b), 1);
        if isempty(i)
            slopes(end + 1) = s; %#ok<AGROW>
            K(end + 1) = q; %#ok<AGROW>
        elseif s.theta > slopes(i).theta
            slopes(i) = s;
            K(i) = q;
        end
    end
    x = [x, frequencies(r)]; %#ok<AGROW>
end
C.more.slopes = slopes;
C.more.K = K;
end

function x = estimates(C, P)
% teeth_tilted from the slopes C.slopes of another design, as the housing page rates the teeth:
% one crown for all teeth of the planets (gbd.calc.housingfea.correction), a corrected helix for
% a mesh of two shafts, whose safety factors then stay.
say = @gbd.calc.shared.say;
short = @(v, l) {gbd.ui.fmtShort(v, 'tr', l), gbd.ui.fmtShort(v, 'en', l)};
x = gbd.audit.result();
made = gbd.calc.planetary.madeRing(C.res);          % a ring as it is made, with shorter teeth
M = struct('f', {}, 'w', {}, 'c', {}, 'KHb', {}, 'SH', {}, 'SF', {});
[slopes, meshes] = deal({});
for s = reshape(C.slopes, 1, [])
    m = meshOf(P, s.a, s.b);
    if isempty(m)
        continue
    end
    w = m.ref.r.Ft * m.f.Kgam / m.b;                % N/mm
    [SH, SF] = deal(m.ref.r.S_H, min(m.ref.r.S_F1, m.ref.r.S_F2));
    if endsWith(m.key, '_pr')
        ring = made(strcmp({made.label_en}, P.planetary(str2double(extractAfter(s.b, 'ring'))).label_en));
        if ~isempty(ring)
            [SH, SF] = deal(ring.SH, ring.SF);
        end
    end
    M(end + 1) = struct('f', 1000 * s.theta * m.b, 'w', w, 'c', ...
        gbd.calc.shared.meshStiffness(m.ref.g, w * m.f.KA).c_gb, 'KHb', m.f.KHb, 'SH', SH, 'SF', SF); %#ok<AGROW>
    [slopes{end + 1}, meshes{end + 1}] = deal(s, m); %#ok<AGROW>
end
planets = cellfun(@(m) endsWith(m.key, {'_sp', '_pr'}), meshes);
for k = 1:numel(M)
    [s, m] = deal(slopes{k}, meshes{k});
    name = {s.name_tr, s.name_en};
    if planets(k)
        group = find(planets);
        r = gbd.calc.housingfea.correction(M(group), m.SH_min, m.SF_min);
        j = group == k;
        all = m.f.KHb + r.K(j) - 1;
        score = r.score(j);
        why = say('audit_reason_teeth_crowned', name, short(r.crown, Inf), short(all, m.f.KHb), m.f.KHb, ...
            short(r.SH(j), m.SH_min), m.SH_min, short(r.SF(j), m.SF_min), m.SF_min);
    else
        score = min(M(k).SH / m.SH_min, M(k).SF / m.SF_min);
        why = say('audit_reason_teeth_helix', name, short(M(k).f, Inf), short(M(k).SH, m.SH_min), m.SH_min, ...
            short(M(k).SF, m.SF_min), m.SF_min);
    end
    c = gbd.calc.check('teeth_tilted', say('audit_check_teeth_tilted'), 'pass', score, 1, '–', ...
        strcat(say('audit_reason_estimate'), {' '}, why));
    y = gbd.audit.result('design.audit', struct('k', 1, 'label_tr', s.name_tr, 'label_en', s.name_en), 'rated', c);
    y.state = 'estimate';
    y.page = 'advanced.housingfea';
    x = [x, y]; %#ok<AGROW>
end
end

function y = own(set, load, c)
% A check of the full check itself; its page is that of the housing.
y = gbd.audit.result('design.audit', set, load, c);
[y.page] = deal('advanced.housingfea');
end

function v = valueOf(r)
% The value of a result row, NaN without the row.
v = NaN;
if ~isempty(r)
    v = r(1).value;
end
end

function why = missingWhy(out)
% Why the housing page gave no result: the reason of its first check that was not evaluated.
c = out.checks(strcmp({out.checks.state}, 'not_evaluated'));
why = gbd.calc.shared.say('audit_reason_no_value');
if ~isempty(c)
    why = {c(1).reason_tr, c(1).reason_en};
end
end

% ---------------------------------------------------------------- the teeth

function m = meshOf(P, a, b)
% The mesh of the design between the parts a and b of the housing: the planets in the ring of
% stage k, the planets on the sun of M1, the second mesh of M3 behind its idlers, else the first
% parallel mesh.
m = P.meshes([]);
if startsWith(b, 'ring')
    k = str2double(extractAfter(b, 'ring'));
    if k <= numel(P.planetary)
        m = P.meshes(strcmp({P.meshes.key}, [P.planetary(k).key '_pr']));
    end
elseif strcmp(a, 'prop') && ~isempty(P.planetary)
    m = P.meshes(strcmp({P.meshes.key}, [P.planetary(end).key '_sp']));
else
    p = P.meshes(~endsWith({P.meshes.key}, {'_sp', '_pr'}));
    k = 1 + startsWith(a, 'idler');
    if k <= numel(p)
        m = p(k);
    end
end
end

function name = pairName(m)
name = {m.label_tr, m.label_en};
end

function [score, why, S] = left(m, k, name)
% What the tilt leaves of the safety factors of the mesh m: the least over the one asked for,
% a sentence that says so, and the two safety factors [S_H, S_F].
all = m.f.KHb + k - 1;
S = [m.ref.r.S_H * sqrt(m.f.KHb / all), min(m.ref.r.S_F1, m.ref.r.S_F2) * m.f.KHb / all];
score = min(S ./ [m.SH_min, m.SF_min]);
short = @(v, l) {gbd.ui.fmtShort(v, 'tr', l), gbd.ui.fmtShort(v, 'en', l)};
why = gbd.calc.shared.say('audit_reason_teeth_tilted', name, short(all, m.f.KHb), m.f.KHb, short(S(1), m.SH_min), m.SH_min, ...
    short(S(2), m.SF_min), m.SF_min);
end

% ---------------------------------------------------------------- the mesh frequencies

function x = frequencies(r)
% The mesh frequency nearest to a natural frequency that was calculated.
ids = {r.out.rows.id};
modes = r.out.rows(~cellfun(@isempty, regexp(ids, '^mode\d+$', 'once')));
mesh = r.out.rows(~cellfun(@isempty, regexp(ids, '^fm\d+$', 'once')));
say = @gbd.calc.shared.say;
if isempty(modes) || isempty(mesh)
    c = gbd.calc.check('mesh_frequencies', say('audit_check_mesh_frequencies'), 'not_evaluated', NaN, NaN, '%', missingWhy(r.out));
    x = own(r.set, 'rated', c);
    return
end
D = 100 * abs([modes.value]' ./ [mesh.value] - 1);
[~, j] = min(min(D, [], 1));
[d, i] = min(D(:, j));
round3 = @(v) {gbd.ui.fmtShort(v, 'tr', Inf), gbd.ui.fmtShort(v, 'en', Inf)};
why = say('audit_reason_mesh_frequencies', {mesh(j).label_tr, mesh(j).label_en}, round3(mesh(j).value), round3(modes(i).value));
top = max([modes.value]);
state = 'pass';
if mesh(j).value > top                              % the natural frequencies near it are not known
    state = 'not_evaluated';
    why = say('audit_reason_mesh_above', {mesh(j).label_tr, mesh(j).label_en}, round3(mesh(j).value), numel(modes), round3(top));
end
c = gbd.calc.check('mesh_frequencies', say('audit_check_mesh_frequencies'), state, d, NaN, '%', why);
x = own(r.set, 'rated', c);
if strcmp(state, 'pass')
    x.state = 'value';
end
end
