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
            tc.verifySubstring(P.meshes(1).label_tr, '31/112');
            tc.verifySubstring(P.meshes(2).label_en, '39/31');
            tc.verifySubstring(P.meshes(3).label_tr, '31/101');
            tc.verifyEqual(P.meshes(1).T1, res.R.in.T_PT, 'RelTol', 1e-12);
            tc.verifyEqual(P.meshes(1).n1, res.R.in.n_PT, 'RelTol', 1e-12);
            tc.verifyEqual(P.planetary.Ts, res.R.in.T_PT * 112 / 31, 'RelTol', 1e-12);
        end

        function testRecomputedPartsEqualTheStoredDesign(tc)
            C = gbd.arch.catalog();
            for code = {C.code}
                res = designCase(code{1});
                P = gbd.arch.parts(res);
                in = res.R.in;
                for m = P.meshes
                    g = gear_geometry(m.z1, m.z2, m.mn, m.beta, m.b, m.internal, m.alpha_n);
                    verifyNumbers(tc, iso6336_lite(g, m.T1, m.n1, m.f), m.ref.r, [code{1} ' ' m.key ' r']);
                    verifyNumbers(tc, iso6336_lite(g, m.K_st * m.T1, m.n1, m.f_st), m.ref.rs, ...
                        [code{1} ' ' m.key ' rs']);
                    verifyNumbers(tc, g, m.ref.g, [code{1} ' ' m.key ' g']);
                end
                for s = P.planetary
                    verifyNumbers(tc, planet_stage(s.zs, s.zp, s.zr, s.N, s.m, s.b, s.Ts, s.ns, in), ...
                        s.ref, [code{1} ' ' s.key]);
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
        tc.verifyEqual(traceValue(res, e.entry, traceName('S_H', e.tag)), e.ref.r.S_H, 'RelTol', 1e-12, what);
        tc.verifyEqual(traceValue(res, e.entry, traceName('S_F,1,st', e.tag)), e.ref.rs.S_F1, ...
            'RelTol', 1e-12, what);
    case 'shafts'
        tc.verifyEqual(traceValue(res, e.entry, traceName('d_o', e.tag)), e.d_o, 'RelTol', 1e-12, what);
        tc.verifyEqual(traceValue(res, e.entry, traceName('n_f', e.tag)), e.ref.sh.n_f, 'RelTol', 1e-12, what);
    case 'bearings'
        tc.verifyEqual(traceValue(res, e.entry, traceName('p', e.tag)), e.ref.p, 'RelTol', 1e-12, what);
end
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
