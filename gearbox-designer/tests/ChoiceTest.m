classdef ChoiceTest < matlab.unittest.TestCase
%CHOICETEST Any design of a search can be chosen, and the run then builds and describes it.
%   The alarm that nothing changes without a choice is PlainDesignTest.BEFORE; here the
%   designs of each architecture are chosen one by one and compared with those the search
%   gave, and stages of other modules, widths and face load factors are built.

    properties (TestParameter)
        code = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)
        function testWithoutAChoiceTheFieldsAreEmpty(tc)
            res = designCase('M4');
            tc.verifyEmpty(res.choice);
            tc.verifyEmpty(res.stale);
            tc.verifyEqual(res.detail, struct());
            tc.verifyFalse(isfield(res.R.in, 'stage'));
        end

        function testEveryDesignCanBeChosen(tc, code)
            % twenty designs of the search, from the lightest to the heaviest: the chosen one
            % is the one of the search, the trace writes its numbers and its guide holds. The search
            % compares its designs before their shafts are sized for more than strength, and so does this test
            res = designCase(code, 'search');
            all_ = res.R.designs;
            if strcmp(code, 'M2')                   % its search keeps one design: those within 60 %
                S = res.params;
                S.own_sizes = false;                % as designCase(code, 'search') runs
                all_ = gbd.arch.m2.run(S, gbd.trace.Recorder(), 'MassBand', 0.6).designs;
            end
            [~, order] = sort(arrayfun(@(L) L.mass.total, all_));
            pick = unique(round(linspace(1, numel(order), 20)));
            D = all_(order(pick));
            took = zeros(1, numel(D));
            for k = 1:numel(D)
                ch = gbd.arch.choice(res, D(k), 'efficiency');
                clock = tic;
                own = gbd.run(res.params, 'Choice', ch, 'OwnSizes', false);
                took(k) = toc(clock);
                at = sprintf('%s, design %d of %d', code, pick(k), numel(order));
                if any(D(k).key.v > D(k).key.v_max)
                    tc.verifyFalse(own.ok, at);     % the search shows no such design either
                    tc.verifyNotEmpty(own.message, at);
                    continue
                end
                tc.assertTrue(own.ok, [at ': ' own.message_en]);
                tc.verifyEqual(asWeighed(own.R.best, D(k)), D(k), 'RelTol', 1e-12, at);
                tc.verifyEqual(own.arch, code);
                tc.verifyEqual(own.mode, 'chosen');
                tc.verifyEqual(own.choice, ch);
                tc.verifyEqual(traceValue(own, 'select', 'm_total'), D(k).mass.total, 'RelTol', 1e-12, at);
                tc.verifyEqual(traceValue(own, 'mass', 'm_total'), own.R.best.mass.total, 'RelTol', 1e-12, at);
                tc.verifyEqual({own.trace.id}, setdiff({res.trace.id}, 'arch.select', 'stable'));
                if any(k == [1, numel(D)])
                    verifyGuide(tc, own.trace);
                    verifyTraceTexts(tc, own.trace);
                end
            end
            fprintf('ChoiceTest: %s, a run with a choice takes %.2f s (longest %.2f)\n', code, median(took), max(took));
            tc.verifyLessThan(median(took), 5);     % about 1 s on a computer of its own (printed above)
        end

        function testWiderStage(tc, code)
            % the lightest design with stages of another width and the next module: the stage
            % is the one the legacy functions give at that module and width, and the whole
            % app reads it (parts, trace, entries)
            res = designCase(code);
            ch = gbd.arch.choice(res, res.R.best, 'margin');
            psi = {0.6, 1.0};
            for k = 1:numel(psi)
                wide = ch;
                list = res.R.in.modules;
                for j = 1:numel(ch.stage)
                    wide.stage(j).psi = psi{k};
                    wide.stage(j).mn = list(find(list > ch.stage(j).mn, 1) + (psi{k} < 0.8));
                end
                own = gbd.run(res.params, 'Choice', wide);
                tc.assertTrue(own.ok, [code ': ' own.message_en]);
                P = gbd.arch.parts(own);
                for m = P.meshes
                    j = str2double(m.key(6));
                    tc.verifyEqual(m.mn, wide.stage(j).mn);
                    d = m.z1 * m.mn / cosd(m.beta);
                    if endsWith(m.key, '_pr') || endsWith(m.key, '_sp')
                        s = P.planetary(strcmp({P.planetary.key}, m.key(1:6)));
                        d = min(s.zs, s.zp) * m.mn;
                    end
                    tc.verifyEqual(m.b, ceil(psi{k} * d), [code ' ' m.key]);
                    r = iso6336_lite(m.ref.g, m.T1, m.n1, m.f);
                    tc.verifyEqual(r.S_H, m.ref.r.S_H, 'RelTol', 1e-9);
                end
                tc.verifyEqual(traceValue(own, 'stage1', 'ψ_1'), psi{k});
                verifyGuide(tc, own.trace);
                verifyTraceTexts(tc, own.trace);
                e = entryOf(own.trace, 'stage1');
                verifySays(tc, strjoin(e.guide_en.meaning, ' '), {'module', 'width'});
                verifySays(tc, strjoin(e.guide_tr.meaning, ' '), {'modül', 'genişlik'});
            end
        end

        function testHigherFaceLoad(tc, code)
            % the same design rated with a higher K_Hbeta: S_H falls with its square root in
            % every mesh of the stage and nowhere else, and a factor no module survives gives
            % the reason in words. The design is the first one with larger modules that holds with
            % both factors
            res = designCase(code);
            ch = gbd.arch.choice(res, res.R.best, 'margin');
            % the first larger modules both ratings pass with: how much larger they may be
            % differs, the line speed ends them in M3, the life of the planet rollers in M2
            list = res.R.in.modules;
            first = ch.stage;
            for c = [2 1 3 0; 1.7 1.7 1.7 1.3]                  % so many modules further, K_Hbeta
                for j = 1:numel(ch.stage)
                    ch.stage(j).mn = list(find(list >= first(j).mn - 1e-9, 1) + c(1));
                end
                ch.stage(1).KHb = 1.15;
                low = gbd.run(res.params, 'Choice', ch);
                ch.stage(1).KHb = c(2);
                high = gbd.run(res.params, 'Choice', ch);
                if low.ok && high.ok
                    break
                end
            end
            tc.assertTrue(low.ok && high.ok, [low.message_en high.message_en]);
            [a, b] = deal(gbd.arch.parts(low).meshes, gbd.arch.parts(high).meshes);
            for k = 1:numel(a)
                x = 1;
                if startsWith(a(k).key, 'stage1')
                    x = sqrt(1.15 / c(2));
                end
                tc.verifyEqual(b(k).ref.r.S_H, a(k).ref.r.S_H * x, 'RelTol', 1e-12, [code ' ' a(k).key]);
                tc.verifyEqual(b(k).f.KHb, 1.15 * (x == 1) + c(2) * (x < 1), 'AbsTol', 1e-12);
            end
            tc.verifyEqual(traceValue(high, 'stage1', 'K_Hβ'), c(2));
            verifyGuide(tc, high.trace);
            verifyTraceTexts(tc, high.trace);
            ch.stage(1).KHb = 30;
            none = gbd.run(res.params, 'Choice', ch);
            tc.verifyFalse(none.ok);
            tc.verifyEmpty(none.choice);
            verifySays(tc, none.message, {'Seçilen tasarım', 'en az'});
            verifySays(tc, none.message_en, {'chosen design', 'at least'});
        end

        function testStaleChoice(tc)
            % an input changed since: the run is the ordinary one and names the input
            res = designCase('M4');
            ch = gbd.arch.choice(res, res.R.designs(end), 'size');
            S = archCase('M4', 9000, 1500, 'SH_min', 1.25);
            own = gbd.run(S, 'Choice', ch);
            plain = gbd.run(S);
            tc.verifyEmpty(own.choice);
            tc.verifyEqual(own.stale.inputs, {'SH_min'});
            tc.verifyEqual(own.stale.choice.goal, 'size');
            tc.verifyTrue(isequaln(own.R, plain.R));
            % the same inputs again: the choice holds
            tc.verifyTrue(gbd.run(res.params, 'Choice', ch).ok);
            % tooth counts that are none of the search
            ch.teeth.zp = ch.teeth.zp + 1;
            own = gbd.run(res.params, 'Choice', ch);
            tc.verifyFalse(own.ok);
            verifySays(tc, own.message, {'diş sayıları', 'yeniden ara'});
        end

        function testChoiceSurvivesTheProjectFile(tc, code)
            % a choice written as JSON and read back gives the same design; what is no choice
            % is refused by name
            res = designCase(code, 'search');
            [~, k] = max(arrayfun(@(L) L.mass.total * all(L.key.v <= L.key.v_max), res.R.designs));
            L = res.R.designs(k);
            ch = gbd.arch.choice(res, L, '', 'Why', {'elle', 'by hand'});
            back = jsondecode(jsonencode(ch));
            own = gbd.run(res.params, 'Choice', back, 'OwnSizes', false);
            tc.assertTrue(own.ok, own.message_en);
            tc.verifyEqual(asWeighed(own.R.best, L), L, 'RelTol', 1e-12);
            tc.verifyEqual(own.choice, ch);
            % and the design the app shows, its shafts sized for every condition, drawn and weighed
            shown = designCase(code);
            file = jsondecode(jsonencode(gbd.arch.choice(shown, shown.R.best, '')));
            own = gbd.run(shown.params, 'Choice', file);
            tc.assertTrue(own.ok, own.message_en);
            tc.verifyEqual(own.R.best, shown.R.best, 'RelTol', 1e-12);
            tc.verifyError(@() gbd.arch.readChoice(rmfield(ch, 'stage')), 'gbd:arch:choice');
            tc.verifyError(@() gbd.arch.readChoice(rmfield(ch, 'teeth')), 'gbd:arch:choice');
        end

        function testMassBandKeepsEveryDesignWithinIt(tc)
            % M2 and M3 prune by mass: with a band every design within it is there, as in the
            % search that prunes nothing
            for c = {'M2', 'M3'}
                S = designCase(c{1}).params;
                run = str2func(['gbd.arch.' lower(c{1}) '.run']);
                all_ = run(S, gbd.trace.Recorder(), 'Prune', false);
                some = run(S, gbd.trace.Recorder(), 'MassBand', 0.1);
                m = sort(arrayfun(@(L) L.mass.total, all_.designs));
                q = sort(arrayfun(@(L) L.mass.total, some.designs));
                least = min(arrayfun(@(L) L.mass.total, all_.designs(arrayfun(@(L) all(L.key.v <= L.key.v_max), all_.designs))));
                tc.verifyEqual(q(q <= 1.1 * least), m(m <= 1.1 * least), c{1});
                tc.verifyGreaterThan(nnz(q <= 1.1 * least), 10, c{1});     % enough of them to compare
                tc.verifyTrue(isequaln(some.best, all_.best));
            end
        end

        function testOptionsAreTheVariantsThatPass(tc, code)
            % options gives every module and width that passes, each the stage of variant
            res = designCase(code);
            in = rmfieldIf(res.R.in, 'stage');
            C = gbd.arch.catalog();
            L = res.R.best;
            t = L;
            if ~strcmp(code, 'M2')
                t = L.t;
            end
            for p = C(strcmp({C.code}, code)).points(in, t)
                V = gbd.arch.stage.options(p.t, p.T, p.n, in, NaN, p.n_lo);
                tc.assertNotEmpty(V);
                for v = V
                    tc.verifyGreaterThanOrEqual([v.S_H / in.SH_min, v.S_F / in.SF_min], [1 1]);
                    tc.verifyGreaterThan(v.mass, 0);
                end
                % the smallest module at the width of the search is that of the search
                at = V([V.psi] == in.psi1);
                one = gbd.arch.stage.only(in, struct('mn', at(1).mn, 'psi', in.psi1, 'KHb', NaN));
                tc.verifyEqual(one.modules, min([at.mn]));
                tc.verifyEqual(one.list, in.modules);
                % a higher face load factor leaves fewer
                tc.verifyLessThan(numel(gbd.arch.stage.options(p.t, p.T, p.n, in, 3, p.n_lo)), numel(V));
            end
        end

        function testPagesReadAChosenDesign(tc)
            % the summary, the comparison of the arrangements, the script and the comparison of
            % two runs take a run with a choice
            res = designCase('M1');
            [~, order] = sort(arrayfun(@(L) L.mass.total, res.R.designs));
            own = gbd.run(res.params, 'Choice', gbd.arch.choice(res, res.R.designs(order(40)), 'efficiency'));
            tc.assertTrue(own.ok, own.message_en);
            for lang = {'tr', 'en'}
                tc.verifyNotEmpty(gbd.report.summaryText(own, lang{1}));
                tc.verifyNotEmpty(gbd.ui.architectureRows(own, lang{1}));
            end
            B = gbd.report.pages.architectures(own);
            tc.verifyTrue(isstruct(B) || iscell(B));
            D = gbd.diff.compare(gbd.diff.digest(res), gbd.diff.digest(own));
            tc.verifyNotEmpty(D);
        end
    end
end

function s = rmfieldIf(s, f)
% s without its field f when it has one.
if isfield(s, f)
    s = rmfield(s, f);
end
end

function L = asWeighed(L, D)
% The chosen design L as the design D of the search: the search draws and weighs only its lightest
% designs, a chosen design always is drawn. Where the search has weighed D, the two masses are compared.
if ~isfield(D.mass, 'drawn')
    L.mass = rmfield(L.mass, 'drawn');
end
end
