classdef PartsTest < matlab.unittest.TestCase
%PARTSTEST The parts of a design (gbd.arch.parts): the meshes, planetary stages, shafts
%   and bearings of every architecture, each with the inputs that give its stored
%   values again through the legacy functions of the design, its trace entry and its
%   labels in both languages.

    methods (Test)
        function testStudyParts(tc)
            res = designCase('M1');
            P = gbd.arch.parts(res);
            tc.verifyEqual(P.arch, 'M1');
            tc.verifyEqual({P.meshes.key}, {'stage1', 'stage2_sp', 'stage2_pr'});
            tc.verifyEqual({P.meshes.entry}, {'stage1', 'stage2', 'stage2'});
            tc.verifyEqual({P.meshes.tag}, {'', 'sp', 'pr'});
            tc.verifyEqual({P.planetary.key}, {'stage2'});
            tc.verifyEqual({P.shafts.key}, {'inp', 'mid', 'prop'});
            tc.verifyEqual({P.shafts.tag}, {'in', 'mid', 'prop'});
            tc.verifyEqual({P.bearings.key}, {'inp_roller', 'inp_QJ', 'mid_roller', 'mid_QJ', ...
                'prop_QJ', 'prop_roller_out', 'prop_roller_in'});
            tc.verifyEqual({P.bearings.tag}, {'in,roller', 'in,QJ', 'mid,roller', 'mid,QJ', ...
                'prop,QJ', 'prop,outer', 'prop,inner'});
            t = res.R.best.t;
            tc.verifySubstring(P.meshes(1).label_tr, sprintf('%d/%d', t.z1, t.z2));
            tc.verifySubstring(P.meshes(2).label_en, sprintf('%d/%d', t.zs, t.zp));
            tc.verifySubstring(P.meshes(3).label_tr, sprintf('%d/%d', t.zp, t.zr));
            tc.verifyEqual(P.meshes(1).T1, res.R.in.T_PT, 'RelTol', 1e-12);
            tc.verifyEqual(P.meshes(1).n1, res.R.in.n_PT, 'RelTol', 1e-12);
            tc.verifyEqual(P.planetary.Ts, res.R.in.T_PT * t.z2 / t.z1, 'RelTol', 1e-12);
        end

        function testOffsetCompoundParts(tc)
            % M3: a mesh of each spur stage, the input, idler and propeller shafts and their
            % seven bearings. The rows of the second stage name its gears 3 and 4. The input
            % shaft carries the resultant of its two meshes, the idler shaft the larger of
            % its two; the idler's gear and pinion are one disc of its critical speed model,
            % which gives their Dunkerley sum (gbd.arch.layout.gearShaft) for any section.
            res = designCase('M3');
            P = gbd.arch.parts(res);
            L = res.R.best;
            in = res.R.in;
            tc.verifyEqual({P.meshes.key}, {'stage1', 'stage2'});
            tc.verifyEqual({P.meshes.entry}, {'stage1', 'stage2'});
            tc.verifyEqual({P.meshes.tag}, {'', ''});
            tc.verifyEmpty(P.planetary);
            tc.verifyEqual({P.shafts.key}, {'inp', 'idler', 'prop'});
            tc.verifyEqual({P.shafts.tag}, {'in', 'mid', 'prop'});
            tc.verifyEqual({P.bearings.key}, {'inp_roller', 'inp_QJ', 'idler_roller', 'idler_QJ', ...
                'prop_QJ', 'prop_roller_out', 'prop_roller_in'});
            tc.verifyEqual({P.bearings.tag}, {'in,roller', 'in,QJ', 'mid,roller', 'mid,QJ', ...
                'prop,QJ', 'prop,outer', 'prop,inner'});
            tc.verifySubstring(P.meshes(1).label_tr, sprintf('%d/%d', L.t.z1, L.t.z2));
            tc.verifySubstring(P.meshes(2).label_en, sprintf('%d/%d', L.t.z3, L.t.z4));
            tc.verifyEqual(P.meshes(1).T1, in.T_PT / 2, 'RelTol', 1e-12);       % one path
            for j = 1:2
                name = sprintf('S_F,%d', j + 2);
                tc.verifyEqual(traceValue(res, 'stage2', name), P.meshes(2).ref.r.(sprintf('S_F%d', j)), ...
                    'RelTol', 1e-12, name);
                tc.verifyEqual(traceValue(res, 'stage2', [name ',st']), ...
                    P.meshes(2).ref.rs.(sprintf('S_F%d', j)), 'RelTol', 1e-12, [name ',st']);
            end
            F = [hypot(L.s1.r.Ft, L.s1.r.Fr), hypot(L.s2.r.Ft, L.s2.r.Fr)];
            tc.verifyEqual(P.shafts(1).F_r, 2 * abs(cos(L.g.alpha)) * F(1), 'RelTol', 1e-12);
            x = P.shafts(2);
            tc.verifyEqual(x.F_r, max(F), 'RelTol', 1e-12);
            tc.verifyEqual([x.T, x.n], [in.T_PT * L.t.u1 / 2, in.n_PT / L.t.u1], 'RelTol', 1e-12);
            tc.verifyEqual([x.crit.L, x.crit.x], [L.idler.L, L.idler.L / 2]);
            m = [rgb_mass('gear2', in, L.s1.g.d2, L.s1.b), rgb_mass('pinion', in, L.s2.g.d1, L.s2.b)];
            tc.verifyEqual(twoDiscs(x.d_o, x.d_i, x.crit.L, L.idler.x, m, in), x.ref.n_cr, 'RelTol', 1e-9);
            for d = x.d_o * [1.1, 1.5]
                tc.verifyEqual(critical_speed('simply_supported', d, x.d_i, x.crit.L, x.crit.m_d, [], in), ...
                    twoDiscs(d, x.d_i, x.crit.L, L.idler.x, m, in), 'RelTol', 1e-9, sprintf('d_o %g mm', d));
            end
        end

        function testRecomputedPartsEqualTheStoredDesign(tc)
            C = gbd.arch.catalog();
            for code = {C.code}
                res = designCase(code{1});
                P = gbd.arch.parts(res);
                in = res.R.in;
                for m = P.meshes
                    g = gear_geometry(m.z1, m.z2, m.mn, m.beta, m.b, m.internal, m.alpha_n);
                    r = iso6336_lite(g, m.T1, m.n1, m.f);
                    Y_X = max(0.8, min(1, 1.05 - 0.01 * m.mn));     % ISO 6336-3: case-hardened or nitrided teeth
                    [r.S_F1, r.S_F2] = deal(r.S_F1 * Y_X, r.S_F2 * Y_X);
                    verifyNumbers(tc, r, m.ref.r, [code{1} ' ' m.key ' r']);
                    verifyNumbers(tc, iso6336_lite(g, m.K_st * m.T1, m.n1, m.f_st), m.ref.rs, ...
                        [code{1} ' ' m.key ' rs']);
                    verifyNumbers(tc, g, m.ref.g, [code{1} ' ' m.key ' g']);
                end
                for s = P.planetary
                    st = gbd.arch.stage.planetStage(s.zs, s.zp, s.zr, s.N, s.m, s.b, s.Ts, s.ns, in);
                    if isfield(in, 'roller')
                        % the rollers with tilt, play and hot oil (ISO/TS 16281)
                        st = gbd.arch.stage.rollerLife(st, s, in);
                    end
                    verifyNumbers(tc, st, s.ref, [code{1} ' ' s.key]);
                end
                for x = P.shafts
                    verifyNumbers(tc, shaft_check(x.d_o, x.d_i, x.T, x.M_alt, x.F_a, x.T_lim, x.M_lim, ...
                        x.F_a_lim, in), x.ref.sh, [code{1} ' ' x.key ' sh']);
                    % the critical speed and its limit are those of the design's trace, and
                    % the crit fields give that critical speed again through the legacy model
                    tc.verifyEqual(x.ref.n_cr, traceValue(res, 'layout.critical', traceName('n_crit', x.tag)), ...
                        'RelTol', 1e-12, [code{1} ' ' x.key ' n_cr']);
                    tc.verifyEqual(x.ref.n_lim, traceValue(res, 'layout.critical', traceName('n_lim', x.tag)), ...
                        'RelTol', 1e-12, [code{1} ' ' x.key ' n_lim']);
                    tc.verifyEqual(critical_speed(x.crit.model, x.d_o, x.d_i, x.crit.L, x.crit.m_d, ...
                        x.crit.a, in), x.ref.n_cr, 'RelTol', 1e-9, [code{1} ' ' x.key ' crit']);
                end
                for b = P.bearings
                    verifyNumbers(tc, bearing_req(b.type, b.F, b.n, b.P0, b.d, in), b.ref, ...
                        [code{1} ' ' b.key]);
                end
            end
        end

        function testEveryArchitectureHasItsParts(tc)
            for a = gbd.arch.catalog()
                res = designCase(a.code);
                P = gbd.arch.parts(res);
                tc.verifyEqual(P.arch, a.code);
                tc.verifyNotEmpty(P.meshes, a.code);
                tc.verifyNotEmpty(P.shafts, a.code);
                if any(strcmp({a.stages.kind}, 'planetary'))
                    tc.verifyNotEmpty(P.planetary, a.code);
                end
                for f = {'meshes', 'planetary', 'shafts', 'bearings'}
                    list = P.(f{1});
                    if isempty(list)
                        continue
                    end
                    keys = {list.key};
                    tc.verifyEqual(numel(unique(keys)), numel(keys), [a.code ' ' f{1} ': a key twice']);
                    for e = list
                        tc.verifyWarningFree(@() entryOf(res.trace, e.entry), [a.code ' ' e.key]);
                        verifyTagInTrace(tc, res, f{1}, e, [a.code ' ' e.key]);
                        for lab = {e.label_tr, e.label_en}
                            tc.verifyTrue(ischar(lab{1}) && ~isempty(strtrim(lab{1})), [a.code ' ' e.key]);
                            tc.verifyFalse(contains(lab{1}, '_'), [a.code ' ' e.key ': ' lab{1}]);
                        end
                        tc.verifyNotEqual(e.label_tr, e.label_en, [a.code ' ' e.key]);
                    end
                end
            end
        end

        function testPlanetBearingKind(tc)
            % the kind of the planet bearing of each planetary stage; a plain stage has the
            % numbers of its own trace, as any other
            for code = {'M1', 'M2', 'M4'}
                kind = @(res) unique({gbd.arch.parts(res).planetary.bearing});
                tc.verifyEqual(kind(designCase(code{1})), {'roller'}, code{1});
                res = plainCase(code{1});
                tc.verifyEqual(kind(res), {'plain'}, code{1});
                for s = gbd.arch.parts(res).planetary
                    tag = '';
                    if strcmp(code{1}, 'M2')        % its two stages number their rows
                        tag = s.key(end);
                    end
                    tc.verifyEqual(traceValue(res, 'layout.bearings', traceName('D', tag)), s.ref.brg.D_or);
                    tc.verifyFalse(any(isfield(s.ref.brg, {'C', 'C0', 'L10_mission', 's0', 'Z'})), code{1});
                end
            end
        end

        function testNoDesignGivesEmptyParts(tc)
            full = gbd.arch.parts(designCase('M1'));
            res = designCase('M1');
            res.R.best = [];
            for P = {gbd.arch.parts([]), gbd.arch.parts(struct('ok', false)), gbd.arch.parts(res)}
                tc.verifyEqual(P{1}.arch, '');
                for f = {'meshes', 'planetary', 'shafts', 'bearings'}
                    tc.verifySize(P{1}.(f{1}), [0 0], f{1});
                    tc.verifyEqual(fieldnames(P{1}.(f{1})), fieldnames(full.(f{1})), f{1});
                end
            end
        end
    end
end

function verifyTagInTrace(tc, res, kind, e, what)
% The tag of part e names the rows of the part in its trace entry: a row of the entry,
% the tag added to its name, holds the value the part stored.
switch kind
    case 'meshes'
        % rows that name no gear: the second stage of M3 names its gears 3 and 4
        % (testOffsetCompoundParts)
        tc.verifyEqual(traceValue(res, e.entry, traceName('S_H', e.tag)), e.ref.r.S_H, 'RelTol', 1e-12, what);
        tc.verifyEqual(traceValue(res, e.entry, traceName('S_H,st', e.tag)), e.ref.rs.S_H, ...
            'RelTol', 1e-12, what);
    case 'shafts'
        tc.verifyEqual(traceValue(res, e.entry, traceName('d_o', e.tag)), e.d_o, 'RelTol', 1e-12, what);
        tc.verifyEqual(traceValue(res, e.entry, traceName('n_f', e.tag)), e.ref.sh.n_f, 'RelTol', 1e-12, what);
    case 'bearings'
        tc.verifyEqual(traceValue(res, e.entry, traceName('p', e.tag)), e.ref.p, 'RelTol', 1e-12, what);
end
end

function n = twoDiscs(d_o, d_i, L, x, m, in)
% The first bending critical speed [rpm] of a shaft of span L [mm] between rigid bearings
% with discs of masses m [kg] at x [mm]: each disc with the stiffness 3 E I L/(x² (L − x)²)
% and the shaft's own mass (legacy critical_speed without a disc) by Dunkerley's formula.
I = pi / 64 * (d_o^4 - d_i^4);
w_s = critical_speed('simply_supported', d_o, d_i, L, 0, [], in) * 2 * pi / 60;
k = 3 * in.shaft_E * I * L ./ (x.^2 .* (L - x).^2) * 1e3;
n = 60 / (2 * pi) / sqrt(1 / w_s^2 + sum(m ./ k));
end

function verifyNumbers(tc, actual, expected, what)
% Every number of expected (a struct, nested structs too) equals that of actual within
% 1e-9: the stored value given again by the recipe of the part.
if isstruct(expected)
    tc.verifyTrue(isstruct(actual), what);
    for f = reshape(fieldnames(expected), 1, [])
        tc.assertTrue(isfield(actual, f{1}), [what ': ' f{1}]);
        verifyNumbers(tc, actual.(f{1}), expected.(f{1}), [what '.' f{1}]);
    end
elseif isnumeric(expected) || islogical(expected)
    tc.verifyEqual(double(actual), double(expected), 'RelTol', 1e-9, 'AbsTol', 1e-12, what);
end
end
