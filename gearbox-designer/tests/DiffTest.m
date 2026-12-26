classdef DiffTest < matlab.unittest.TestCase
%DIFFTEST What two results have in common and where they differ: the digest of a run
%   (gbd.diff.digest), the check nearest to its limit (gbd.diff.margins), the comparison
%   (gbd.diff.compare) and the quantities in words (gbd.diff.quantity).

    methods (Test)
        function testDigestHoldsTheRun(tc)
            % the design, the masses and the checks of the study as the run gave them
            res = diffCase('M1');
            G = gbd.diff.digest(res);
            tc.verifyEqual({G.ok, G.arch, G.version}, {true, 'M1', 1});
            tc.verifyEqual({G.design.stages.z}, {[31 90], [35 43 121]});
            tc.verifyEqual([G.design.stages.m], [2 2]);
            tc.verifyEqual([G.design.stages.b], [52 56]);
            tc.verifyEqual({G.design.shafts.tag}, {'in', 'mid', 'prop'});
            L = res.R.best;
            tc.verifyEqual([G.design.shafts.d_o], [L.inp.sh.d_o, L.mid.sh.d_o, L.prop.sh.d_o]);
            tc.verifyEqual(G.masses(end), struct('name', 'total', 'mass', gbd.arch.massOf(res.R.best)));
            tc.verifyEqual(sum([G.masses(1:end - 1).mass]), G.masses(end).mass, 'RelTol', 1e-12);
            tc.verifyEqual(G.eta, gbd.calc.efficiency.designLosses(res).eta);
            tc.verifyLessThan(G.band(1), G.band(2));
            tc.verifyEqual(numel(G.checks), numel(vertcat(res.trace.checks)));
            c = G.checks(strcmp({G.checks.name}, 'S_H,sp'));
            tc.verifyEqual(c.value, traceValue(res, 'stage2', 'S_H,sp'));
            tc.verifyEqual(c.margin, c.value / 1.2, 'RelTol', 1e-12);
            tc.verifyEqual({c.step, c.unit, c.about}, {'stage2', '–', 'design'});
            % where a value comes from, by the ids in its source; a result has none
            row = @(step, name) G.rows(strcmp({G.rows.step}, step) & strcmp({G.rows.name}, name));
            tc.verifyEqual(row('stage1', 'T_design').from, 'derived.torque');
            tc.verifyEqual(row('stage1', 'S_H,min').from, 'SH_min');
            tc.verifyEqual(row('stage1', 'K_A').from, 'assumption');
            tc.verifyEqual(row('layout.bearings', '(t, F_thrust)_j').from, 'mission_t mission_F_N');
            tc.verifyEqual(row('layout.shafts', 'M_1P').from, 'M_1P_Nm');
            tc.verifyEqual(row('stage1', 'S_H').from, '');
        end

        function testDigestIsSmall(tc)
            % at most 200 kB in the history file, for the study and for an automatic run
            for res = {diffCase('M1'), diffCase('M4')}
                G = gbd.diff.digest(res{1});
                file = [tempname '.mat'];
                clean = onCleanup(@() delete(file));
                save(file, 'G');
                tc.verifyLessThan(dir(file).bytes, 200e3);
                clear clean
            end
        end

        function testDigestReadsBack(tc)
            for res = {diffCase('M1'), diffCase('M4', 'P_TO_kW', 12000)}
                G = gbd.diff.digest(res{1});
                file = [tempname '.mat'];
                clean = onCleanup(@() delete(file));
                save(file, 'G');
                S = load(file);
                tc.verifyTrue(isequaln(S.G, G));
                D = gbd.diff.compare(G, S.G);
                tc.verifyEqual(D.verdict, ternary(G.ok, 'identical', 'failed'));
                clear clean
            end
        end

        function testSameRunIsIdentical(tc)
            res = diffCase('M1');
            D = gbd.diff.compare(gbd.diff.digest(res), gbd.diff.digest(res));
            tc.verifyEqual(D.verdict, 'identical');
            tc.verifyEmpty(D.inputs);
            tc.verifyEqual(unique({D.rows.state}), {'same'});
            tc.verifyEqual(unique({D.checks.state}), {'same'});
            tc.verifyTrue(all([D.design.same]));
            tc.verifyTrue(D.governing.same);
            tc.verifyEqual([D.masses.delta], zeros(1, numel(D.masses)));
            % a difference of a last bit is none, one of a millionth is
            [G, H] = deal(gbd.diff.digest(res));
            k = find(strcmp({H.rows.name}, 'S_H,sp') & strcmp({H.rows.from}, ''));
            H.rows(k).value = G.rows(k).value * (1 + 1e-12);
            tc.verifyEqual(gbd.diff.compare(G, H).verdict, 'identical');
            H.rows(k).value = G.rows(k).value * (1 + 1e-6);
            tc.verifyEqual(gbd.diff.compare(G, H).verdict, 'margins');
        end

        function testChangedInputsAreListed(tc)
            % what the user changed, and apart from it what follows
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 984.5, 'MTOW_kg', 6000));
            D = gbd.diff.compare(gbd.diff.digest(a), gbd.diff.digest(b));
            own = D.inputs(strcmp({D.inputs.kind}, 'input'));
            tc.verifyEqual({own.id}, {'P_TO_kW', 'MTOW_kg'});
            tc.verifyEqual([own(1).a, own(1).b], [895 984.5]);
            tc.verifyEqual(own(1).change, 0.1, 'AbsTol', 1e-12);
            tc.verifyEqual({own(1).label_tr, own(1).unit, own(1).source_b}, {'Kalkış gücü', 'kW', 'kullanıcı'});
            derived = D.inputs(strcmp({D.inputs.kind}, 'derived'));
            tc.verifyTrue(all(ismember({'P_rated_kW', 'T_TO_Nm', 'T_design_Nm'}, {derived.id})));
            tc.verifyFalse(any(ismember({'n_out_rpm', 'M_gyro_Nm', 'P_MC_kW'}, {D.inputs.id})));
            r = D.rows(strcmp({D.rows.step}, 'derived.torque') & strcmp({D.rows.name}, 'T_design'));
            tc.verifyEqual({r.state, r.a, r.b}, {'changed', a.params.T_design_Nm, b.params.T_design_Nm});
            tc.verifyEqual(r.change, 0.1, 'AbsTol', 1e-12);
        end

        function testARunBeforeTheWidthWasAnInput(tc)
            % a run made before the face width ratio was an input had 0.8 in every stage and
            % did not save it. Compared with a run with that ratio nothing differs; with one
            % that searches it the ratio is an input that was removed. Its inputs come back
            % with the ratio searched and a note that says so, once and in both languages
            G = gbd.diff.digest(diffCase('M4'));
            [old, now] = deal(G);
            old.params = rmfield(old.params, 'face_width_ratio');
            old.sources = rmfield(old.sources, 'face_width_ratio');
            now.params.face_width_ratio = 0.8;
            D = gbd.diff.compare(old, now);
            tc.verifyEmpty(D.inputs);
            tc.verifyEqual(D.verdict, 'identical');
            now.params.face_width_ratio = NaN;
            D = gbd.diff.compare(old, now);
            tc.verifyEqual({D.inputs.id}, {'face_width_ratio'});
            tc.verifyEqual([D.inputs.a, D.inputs.b], [0.8 NaN]);
            tc.verifyEqual(D.a.params.face_width_ratio, 0.8);
            e = struct('inputs', struct('values', old.params, 'sources', old.sources));
            [reg, notes] = gbd.history.registry(e);
            tc.verifyTrue(isnan(reg.value('face_width_ratio')));
            tc.assertNumElements(notes, 1);
            tc.verifySubstring(notes.msg_tr, '0,8');
            tc.verifySubstring(notes.msg_en, '0.8');
            e.inputs.values = G.params;
            [~, notes] = gbd.history.registry(e);
            tc.verifyEmpty(notes);
        end

        function testGoverningLimitOfTheStudy(tc)
            % the smallest margin of the checks about the design, found here on its own; the
            % tip speed (margin 1.0016) and the band of the selection are not among them
            res = diffCase('M1');
            [C, k] = gbd.diff.margins(gbd.diff.digest(res).checks);
            least = Inf;
            for e = res.trace'
                if startsWith(e.id, {'stage', 'layout'})
                    for c = e.checks'
                        m = c.value / c.limit;
                        if strcmp(c.op, '<=')
                            m = 1 / m;
                        end
                        if m < least
                            [least, at] = deal(m, {e.id, c.quantity});
                        end
                    end
                end
            end
            tc.verifyEqual({C(k).step, C(k).name}, at);
            tc.verifyEqual({C(k).step, C(k).name}, {'stage2', 'S_H,sp'});
            tc.verifyEqual(C(k).margin, least, 'RelTol', 1e-12);
            % the check of an input does not govern, even at its limit
            tip = strcmp({C.name}, 'M_tip');
            tc.verifyEqual(C(tip).about, 'input');
            [atLimit, was] = deal(C, k);
            atLimit(tip).value = atLimit(tip).limit;
            [~, k] = gbd.diff.margins(atLimit);
            tc.verifyEqual(k, was);
            tc.verifyEqual(C(strcmp({C.name}, 'm_drawn')).about, 'search');
            % an infinite value does not govern, and no design check gives none
            [~, k] = gbd.diff.margins(C(strcmp({C.about}, 'search')));
            tc.verifyEmpty(k);
            c = C(strcmp({C.name}, 'S_H,sp'));
            c.value = Inf;
            [~, k] = gbd.diff.margins(c);
            tc.verifyEmpty(k);
        end

        function testMarginsWithoutASize(tc)
            % a value or a limit at 0 or below has no quotient: held or not is all it says, and
            % a strict check fails at its limit
            C = struct('step', 'stage1', 'name', 'x', 'value', {0, -3, 2, 5, -1, 1, 0}, ...
                'op', {'<=', '<=', '<=', '<', '>=', '>=', '<='}, 'limit', {4, 4, 0, 5, -2, 0, 0});
            C = gbd.diff.margins(C);
            tc.verifyEqual([C.pass], logical([1 1 0 0 1 1 1]));
            tc.verifyEqual([C.margin], [Inf Inf 0 1 Inf Inf Inf]);
        end

        function testSameTeethOtherMargins(tc)
            % a tooth root factor the design already has: the gearbox stays, its limits move
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'SF_min', 1.6));
            D = gbd.diff.compare(gbd.diff.digest(a), gbd.diff.digest(b));
            tc.verifyEqual(D.verdict, 'margins');
            tc.verifyTrue(all([D.design.same]));
            c = D.checks(strcmp({D.checks.name}, 'S_F,1,sp'));
            tc.verifyEqual([c.limit_a, c.limit_b], [1.5 1.6]);
            tc.verifyEqual(c.value_a, c.value_b);
            tc.verifyEqual(c.margin_b, c.margin_a * 1.5 / 1.6, 'RelTol', 1e-12);
            tc.verifyEqual(c.state, 'changed');
            tc.verifyEqual(D.masses(end).delta, 0);
        end

        function testAnotherDesign(tc)
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 1790, 'P_MC_kW', 1790));
            D = gbd.diff.compare(gbd.diff.digest(a), gbd.diff.digest(b));
            tc.verifyEqual(D.verdict, 'design');
            tc.verifyTrue(any(~[D.design.same]));
            tc.verifyEqual(D.masses(end).delta, gbd.arch.massOf(b.R.best) - gbd.arch.massOf(a.R.best), 'RelTol', 1e-12);
            tc.verifyEqual(sum([D.masses(1:end - 1).delta]), D.masses(end).delta, 'RelTol', 1e-9);
            tc.verifyEqual(D.eta.delta, D.eta.b - D.eta.a);
        end

        function testAnotherArchitecture(tc)
            % only what both have is compared; the rest is on one side
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'axis_layout', 'offset'));
            D = gbd.diff.compare(gbd.diff.digest(a), gbd.diff.digest(b));
            tc.verifyEqual([{D.verdict}, D.arch], {'architecture', 'M4', b.arch});
            tc.verifyNotEqual(b.arch, 'M4');
            state = @(step, name) D.rows(strcmp({D.rows.step}, step) & strcmp({D.rows.name}, name)).state;
            tc.verifyEqual(state('derived.torque', 'T_design'), 'same');
            tc.verifyEqual(state('stage1', 'S_H,sp'), 'only_a');
            tc.verifyEqual(state('stage1', 'S_H'), 'only_b');
            only = D.rows(strcmp({D.rows.state}, 'only_b'));
            tc.verifyTrue(all(cellfun(@isempty, {only.a})) && all(isnan([only.change])));
            tc.verifyEqual(D.masses(1).name, 'gears');          % the gears of both as one part
            tc.verifyEqual(sum([D.masses(1:end - 1).b]), gbd.arch.massOf(b.R.best), 'RelTol', 1e-9);
            c = D.candidates(strcmp({D.candidates.code}, 'M4'));
            tc.verifyEqual({c.status_a, c.status_b}, {'ranked', 'screened'});
        end

        function testFailedRunIsCompared(tc)
            % one run gave no design: its message is there, its mass is no 0 kg
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 12000));
            tc.assertFalse(b.ok);
            D = gbd.diff.compare(gbd.diff.digest(a), gbd.diff.digest(b));
            tc.verifyEqual(D.verdict, 'failed');
            tc.verifyEqual(D.ok, [true false]);
            tc.verifyEqual({D.b.message_tr, D.b.message_en}, {b.message, b.message_en});
            tc.verifyNotEmpty(D.b.message_tr);
            tc.verifyTrue(isnan(D.masses(end).b) && isfinite(D.masses(end).a));
            tc.verifyEmpty(D.governing.b);
            tc.verifyTrue(any(strcmp({D.inputs.id}, 'P_TO_kW')));
            % inputs that conflict stop the run before its trace
            c = diffCase('M4', 'P_MC_kW', 1000);
            tc.assertEmpty(c.trace);
            D = gbd.diff.compare(gbd.diff.digest(c), gbd.diff.digest(c));
            tc.verifyEqual(D.verdict, 'failed');
            tc.verifyEmpty(D.rows);
        end

        function testEveryCheckHasWords(tc)
            % every check of a design of every architecture, rollers and plain bearings
            [tr, en] = gbd.diff.quantity('S_H,sp');
            tc.verifyEqual(tr, 'güneş–planet kavramasının çukurlaşma emniyet katsayısı');
            tc.verifyEqual(en, 'pitting safety factor of the sun–planet mesh');
            [tr, en] = gbd.diff.quantity('S_H,st', 'stage2', 2);
            tc.verifyEqual(tr, 'ikinci kademede kısa süreli torkta dişlerin çukurlaşma emniyet katsayısı');
            tc.verifyEqual(en, 'pitting safety factor of the teeth at the short-time torque in the second stage');
            tc.verifyEqual(gbd.diff.quantity('n_f,mid', 'layout.shafts', 2), 'ara milin yorulma emniyet katsayısı');
            tc.verifyEqual(gbd.diff.quantity('K_Hβ'), '');
            runs = [cellfun(@designCase, {gbd.arch.catalog().code}, 'UniformOutput', false), {plainCase('M4'), plainCase('M2')}];
            for r = runs
                G = gbd.diff.digest(r{1});
                C = G.checks(strcmp({G.checks.about}, 'design'));
                names = cell(numel(C), 2);
                for k = 1:numel(C)
                    [names{k, :}] = gbd.diff.quantity(C(k).name, C(k).step, numel(G.design.stages));
                    tc.verifyFalse(any(cellfun(@isempty, names(k, :))), [G.arch ' ' C(k).step ' ' C(k).name]);
                    tc.verifyFalse(any(contains(names(k, :), {'_', '%'})), names{k, 1});
                end
                for j = 1:2                                      % no two checks read alike
                    tc.verifyEqual(numel(unique(names(:, j))), size(names, 1), G.arch);
                end
            end
        end
    end
end

function x = ternary(tf, a, b)
x = b;
if tf
    x = a;
end
end
