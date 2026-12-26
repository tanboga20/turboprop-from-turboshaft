function [x, C] = housingRows(C)
%HOUSINGROWS What the finite elements of the housing say beyond the checks of their page.
%   [x, C] = gbd.audit.housingRows(C) for the context C of gbd.audit.sources reads the
%   calculations of the housing page (C.runs.advanced_housingfea) and gives the checks
%   (gbd.audit.result, tool 'design.audit')
%     teeth_tilted       per mesh at the design torque: the least of S_H/S_H,min and
%                        S_F/S_F,min, at least 1, when the tilt of the housing adds its own part
%                        to the load distribution factor of the sizing, K = K_Hβ + K_tilt - 1. The
%                        flank falls with 1/sqrt(K), the root with 1/K, which is no better than it
%                        is, as K_Fβ grows no faster than K_Hβ (ISO 6336-1). Without crown or
%                        correction of the teeth
%     housing_vibration  the safety of the housing against fatigue when it vibrates as much as an engine may
%                        that is accepted (gbd.audit.castVibration), on top of its steady stress. To
%                        stand it is enough, not necessary: a housing that does not is not evaluated, and
%                        the row says how much the engine test may measure. It never fails a design
%     mesh_vibration     the acceleration the housing bears at the lowest mesh frequency, a value without a
%                        limit, to be set against the one measured on the engine
%   Once the housing page has its own check of the teeth ('teeth'), that one counts and
%   teeth_tilted is left out. Until then the mesh of sun and planets is not evaluated: the page
%   does not calculate its tilt.
%   And into C.more go the slopes and the load distribution factors (A.slopes and A.K of
%   gbd.audit.run). Without that calculation but with C.slopes, the slopes of another design of
%   the same arrangement, teeth_tilted is an estimate from them: a slope over the width of the
%   teeth of this design, with the correction of the teeth the housing page counts on.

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
    if limit                                        % its strength stands on the page of the housing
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
        q = struct('name_tr', name{1}, 'name_en', name{2}, 'assumed', M.KHb(j), 'K', max(M.KHb(j), gbd.audit.limit('load_spread', 'N') + k - 1), ...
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
    x = [x, vibration(r)]; %#ok<AGROW>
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
MADE = gbd.audit.limit('load_spread', 'N');
made = gbd.calc.planetary.madeRing(C.res);          % a ring as it is made, with shorter teeth
M = struct('f', {}, 'w', {}, 'c', {}, 'KHb', {}, 'KHb_made', {}, 'SH', {}, 'SF', {});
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
        gbd.calc.shared.meshStiffness(m.ref.g, w * m.f.KA).c_gb, 'KHb', m.f.KHb, 'KHb_made', MADE, 'SH', SH, 'SF', SF); %#ok<AGROW>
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
        all = r.K(j);                               % from all deviations together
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
all = max(m.f.KHb, gbd.audit.limit('load_spread', 'N') + k - 1);
S = [m.ref.r.S_H * sqrt(m.f.KHb / all), min(m.ref.r.S_F1, m.ref.r.S_F2) * m.f.KHb / all];
score = min(S ./ [m.SH_min, m.SF_min]);
short = @(v, l) {gbd.ui.fmtShort(v, 'tr', l), gbd.ui.fmtShort(v, 'en', l)};
why = gbd.calc.shared.say('audit_reason_teeth_tilted', name, short(all, m.f.KHb), m.f.KHb, short(S(1), m.SH_min), m.SH_min, ...
    short(S(2), m.SF_min), m.SF_min);
end

% ---------------------------------------------------------------- the vibration

function x = vibration(r)
% What the housing bears of the vibration below and at the mesh frequencies.
say = @gbd.calc.shared.say;
round3 = @(v) {gbd.ui.fmtShort(v, 'tr', Inf), gbd.ui.fmtShort(v, 'en', Inf)};
names = {say('audit_check_housing_vibration'), say('audit_check_mesh_vibration')};
at = @(what) r.out.rows(~cellfun(@isempty, regexp({r.out.rows.id}, what, 'once')));
[modes, excited, mesh] = deal(at('^mode\d+$'), at('^exc\d+$'), at('^fm\d+$'));
sigma = valueOf(at('^sigma_thin$'));
need = {'E_MPa', 'rho_kgm3', 'Sa_MPa', 'Rm_MPa', 'Cf', 'Smin'};
known = all(cellfun(@(id) isfield(r.in, id) && isscalar(r.in.(id)) && r.in.(id) > 0, need));
if isnan(sigma) || ~known || isempty(modes) || isempty(excited)
    why = missingWhy(r.out);
    x = own(r.set, 'rated', [gbd.calc.check('housing_vibration', names{1}, 'not_evaluated', NaN, NaN, '–', why), ...
        gbd.calc.check('mesh_vibration', names{2}, 'not_evaluated', NaN, NaN, 'g', why)]);
    return
end
v = gbd.audit.castVibration(r.in, sigma, [excited.value]);
[margin, i, j] = gbd.calc.housingfea.resonance([modes.value], [excited.value]);
near = {{excited(j).label_tr, excited(j).label_en}, round3(excited(j).value), i, round3(modes(i).value)};
if margin < r.in.margin_pct
    first = say('audit_reason_housing_near', near{:});
else
    first = say('audit_reason_housing_away', round3(margin));
end
c = gbd.calc.shared.limitCheck('housing_vibration', names{1}, v.safety, r.in.Smin, '–', 'min', missingWhy(r.out));
numbers = {round3(v.amplitude), round3(sigma)};
steady = say('audit_reason_housing_steady', numbers{2});
if strcmp(c.state, 'pass')
    why = strcat(first, {' '}, say('audit_reason_housing_stands', numbers{:}, round3(round(v.allowed))));
else                                                % an engine may well vibrate less than the limit
    c.state = 'not_evaluated';
    t = v.test;
    why = strcat(first, {' '}, say('audit_reason_housing_unsure', numbers{:}), {' '}, ...
        say(['audit_reason_housing_test_' t.unit], round3(round(t.f_Hz)), round3(t.stands), round3(t.limit), ...
        round3(round(v.allowed))), {' '}, say('audit_reason_housing_open'));
    if v.allowed == 0                               % the steady stress leaves nothing for a vibration
        why = strcat(steady, {' '}, say('audit_reason_housing_weak'));
    end
end
[c.reason_tr, c.reason_en] = deal(why{:});
x = own(r.set, 'rated', c);
if isempty(mesh)
    return
end
[f, k] = min([mesh.value]);
g = 2 * pi * f * v.allowed / 9806.65;
why = say('audit_reason_mesh_vibration', {mesh(k).label_tr, mesh(k).label_en}, round3(f), round3(g));
if g == 0
    why = steady;
end
c = gbd.calc.check('mesh_vibration', names{2}, 'pass', g, NaN, 'g', why);
y = own(r.set, 'rated', c);
y.state = 'value';
x = [x, y];
end
