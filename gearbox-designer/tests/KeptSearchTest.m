classdef KeptSearchTest < matlab.unittest.TestCase
    % The rounds of gbd.size.settle size a design again without searching ('Keep' of gbd.run), and the
    % arrangements beside each other are settled at the end. The T56 has two of them.

    properties
        First       % the run before the temperatures are known
    end

    methods (TestClassSetup)
        function search(tc)
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 't56_a1');
            [~, grades] = gbd.arch.baseInputs(reg.toStruct());      % fixed, so that no round changes them
            for p = gbd.mat.inputs()
                if isfield(grades, p.part)
                    reg.set(p.id, strrep(grades.(p.part).grade, '-', '_'));
                end
            end
            tc.First = gbd.run(reg);
            tc.assertTrue(tc.First.ok, tc.First.message_en);
        end
    end

    methods (Test)
        function testKeptDesignIsTheOneOfTheSearch(tc)
            % the same teeth beside the same other designs, with the shaft it was told, and no search
            first = tc.First;
            keep = struct('arch', first.arch, 'choice', gbd.arch.choice(first, first.R.best, 'mass'), ...
                'candidates', first.candidates, 'same', true);
            words = {};
            same = gbd.run(first.params, 'Keep', keep);
            tc.verifyEqual(same.R.best, first.R.best);
            tc.verifyEqual([same.candidates.rank], [first.candidates.rank]);
            r = gbd.run(first.params, 'Keep', keep, 'LeastBore', struct('arch', first.arch, 'prop', [160 0 0]), ...
                'Progress', @(code, ~, ~) note(code));
            tc.assertTrue(r.ok, r.message_en);
            tc.verifyFalse(any(startsWith(words, 'width_')));
            [now, was] = deal(gbd.arch.choice(r, r.R.best, 'mass'), keep.choice);
            tc.verifyEqual({now.teeth, now.stage}, {was.teeth, was.stage});
            tc.verifyGreaterThan(gbd.arch.massOf(r.R.best), gbd.arch.massOf(first.R.best));
            tc.verifyEqual(r.R.designs, first.R.designs);
            tc.verifyEqual(r.R.found, first.R.best);
            own = cellfun(@(L) isequaln(L, r.R.best), r.R.best_N);
            tc.verifyEqual(nnz(own), 1);
            tc.verifyEqual(r.R.best_N(~own), first.R.best_N(~own));
            other = strcmp({r.candidates.status}, 'ranked') & ~strcmp({r.candidates.code}, r.arch);
            tc.verifyEqual([r.candidates(other).mass], [first.candidates(other).mass]);
            % the page of the selection keeps the numbers of the search and tells the mass of now
            [a, b] = deal(r.trace(strcmp({r.trace.id}, 'select')), first.trace(strcmp({first.trace.id}, 'select')));
            tc.verifyEqual(a.outputs, b.outputs);
            tc.verifyNumElements(a.guide_en.meaning, numel(b.guide_en.meaning) + 1);
            tc.verifySubstring(a.guide_en.meaning{end}, 'The teeth stayed the same');
            % and the summary puts masses of one kind beside each other
            T = gbd.report.summaryText(r, 'en');
            tc.verifySubstring(T, 'before the temperatures were calculated');
            tc.verifySubstring(T, sprintf('%.2f kg', gbd.arch.massOf(first.R.best)));

            function note(code)
                words{end + 1} = code;
            end
        end

        function testArrangementsBesideEachOtherAreSettled(tc)
            % the masses beside each other are of designs at their temperatures, also from the project file.
            % The other one gets a mass here with which it could be the lighter one, so that it is settled.
            first = tc.First;
            k = strcmp({first.candidates.status}, 'ranked');
            other = k & ~strcmp({first.candidates.code}, first.arch);
            tc.assertTrue(any(other));
            [first.candidates(other).mass] = deal(1.001 * gbd.arch.massOf(first.R.best));
            res = gbd.size.settle(first);
            tc.assertEmpty(res.choice);
            tc.assertGreaterThan(res.R.sized.hot.tried, 0);
            k = strcmp({res.candidates.status}, 'ranked');
            for c = res.candidates(other)           % settled, or without a design and with the reason
                if strcmp(c.status, 'ranked')
                    tc.verifyTrue(isfield(c.R.sized, 'grades'), c.code);
                else
                    tc.verifyEmpty(c.R, c.code);
                    tc.verifySubstring(c.reason_en, 'has a mass of', c.code);
                end
            end
            tc.verifyEqual(res.candidates(strcmp({res.candidates.code}, res.arch)).rank, 1);
            [~, order] = sort([res.candidates(k).mass]);
            tc.verifyEqual([res.candidates(k).rank], arrayfun(@(j) find(order == j), 1:nnz(k)));
            w = jsondecode(jsonencode(gbd.size.written(res)));
            back = gbd.size.rebuild(res.params, [], w);
            tc.assertTrue(back.ok, back.message_en);
            tc.verifyEqual([back.candidates(k).mass], [res.candidates(k).mass], 'RelTol', 1e-9);
            tc.verifyEqual([back.candidates.rank], [res.candidates.rank]);
        end
    end
end
