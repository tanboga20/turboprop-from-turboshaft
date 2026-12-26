classdef FeaResultsTest < matlab.unittest.TestCase
%FEARESULTSTEST The finite element results that come with the app (data/fea).
%   Whether they still are the results of the library engines: the calculations and the
%   designs they were made from against those of now (gbd.fea.outdated). A failure of the
%   first two tests means that the results have to be made again, not that they are wrong
%   for the design they were made from: make_fea_results says how. Then what is stored:
%   every analysis of every layout with a design, with a drawing and a verdict. The designs are
%   made again for the benchmark engines only: the calculations are the same for all.

    properties (TestParameter)
        engine = reshape(cellstr(gbd.lib.engines('benchmark').id), 1, [])
    end

    methods (Test)
        function testCalculationsAreThoseOfTheResults(tc)
            tc.assumeFalse(duringWork(), 'made again once, when the program is finished');
            tc.verifyEmpty(gbd.fea.outdated(), renew(gbd.fea.outdated()));
        end

        function testDesignsAreThoseOfTheResults(tc, engine)
            tc.assumeFalse(duringWork(), 'made again once, when the program is finished');
            why = gbd.fea.outdated(engine);
            why = why(startsWith(why, engine));
            tc.verifyEmpty(why, renew(why));
        end

        function testEveryEngineOfTheLibraryIsHere(tc)
            E = gbd.lib.examples();
            ids = unique(E.example(E.param == "name_tr"));
            T = gbd.fea.library('results');
            tc.verifyEqual(sort(reshape(unique(T.engine), 1, [])), sort(reshape(ids, 1, [])), ...
                'make_fea_results(<engine>) makes those of a new engine');
        end

        function testWhatIsStored(tc, engine)
            [R, L] = gbd.fea.library(engine);
            tc.verifyEqual({L.arch}, {'M0', 'M1', 'M2', 'M3', 'M4'});
            tc.verifyEqual(nnz([L.chosen]), 1);
            tc.verifyTrue(all([L([L.chosen]).ok]));
            tc.verifyTrue(all(~cellfun(@isempty, {L(~[L.ok]).reason_tr})));
            tc.verifyTrue(all(~cellfun(@isempty, {L(~[L.ok]).reason_en})));
            tc.verifyEmpty(setdiff({R.arch}, {L([L.ok]).arch}));
            for l = L([L.ok])
                mine = R(strcmp({R.arch}, l.arch));
                expected = {gbd.fea.analyses().id};
                tc.verifyEmpty(setdiff(setdiff(expected, {mine.analysis}), {'carrierfea'}), l.arch);
            end
            T = gbd.fea.library('results');
            T = T(T.engine == engine, :);
            tc.verifyEqual(T.key, reshape(string({R.key}), [], 1));
            for r = R
                what = sprintf('%s %s %s %d', engine, r.arch, r.analysis, r.part);
                tc.verifyEqual(r.key, gbd.fea.fingerprint(r.analysis, r.in), what);
                V = gbd.fea.verdict(r);
                tc.verifyEqual(V.state, r.out.headline.state, what);
                tc.verifyNotEmpty(V.meaning_tr, what);
                tc.verifyNotEmpty(V.meaning_en, what);
                gbd.calc.validateOut(gbd.fea.resultOf(r), gbd.calc.(r.analysis).spec());
                if isempty(r.picture)               % without its frequencies the torsion has nothing to draw
                    tc.verifyEqual({r.analysis, V.state}, {'torsion', 'not_evaluated'}, what);
                    continue
                end
                for lang = {'tr', 'en'}
                    q = r.picture.(lang{1});
                    tc.verifyEqual(reshape(q.png(2:4), 1, []), uint8('PNG'), what);
                    tc.verifyNotEmpty(q.title, what);
                end
            end
        end

        function testTheRepositoryStaysSmall(tc)
            d = dir(fullfile(fileparts(fileparts(which('gbd.run'))), 'data', 'fea', '*'));
            tc.verifyLessThan(sum([d.bytes]) / 2^20, 20, 'MB in data/fea');
        end
    end
end

function t = renew(why)
t = sprintf(['The results in data/fea are out of date. Make them again: make_fea_results in a ' ...
    'MATLAB with the PDE Toolbox (its help says how to share it out), then commit data/fea.\n%s'], strjoin(why, newline));
end
