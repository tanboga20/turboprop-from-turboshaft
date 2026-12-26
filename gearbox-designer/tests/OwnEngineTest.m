classdef OwnEngineTest < matlab.unittest.TestCase
%OWNENGINETEST A user's own engine and propeller get what an engine of the library gets.
%   Three engines entered value by value as a user enters an engine of his own
%   (ownEngine, tests/fixtures/own_engines.csv: published data with their documents): a small
%   one, a large one and one with an odd ratio. With the inputs the app insists on, and with
%   everything published, each gets its design, every calculation and every file; what is left
%   out is asked for by name, with the reason. The finite elements, the goals and the changes of
%   an input need minutes: they are in ownRun, which takes all eight engines of the fixture
%   through every step before a release. testEveryStep takes some 15 minutes an engine, so its
%   steps stand in three parts.

    properties (TestParameter)
        id = struct('small', 'm601e', 'large', 'tp400', 'odd', 'tpe331_10t')
        which = {'asked', 'all'}
        part = {'drawings', 'papers', 'rest'}       % the steps in three parts, so that three machines can share them
    end

    properties (Constant)
        % the steps that search the design again or need finite elements of the housing
        LONG = {'advanced.housingfea', 'advanced.housingtherm', 'change.power', 'change.speed', 'explain.power', 'explain.speed', ...
            'design.sensitivity', 'report.calcs', 'own.check', 'own.fea', 'own.goals'}
    end

    methods (Test)
        function testEveryValueNamesItsDocument(tc)
            for e = reshape(ownEngine(), 1, [])
                [~, ~, T] = ownEngine(e{1}, 'all');
                tc.verifyTrue(all(ismember(T.kind, ["published", "derived", "assumed", "chosen"])), e{1});
                tc.verifyTrue(all(strlength(T.source) > 0), e{1});
                tc.verifyEqual(numel(unique(T.param)), height(T), e{1});
            end
        end

        function testTheAskedInputsAreEnough(tc, id, which)
            [reg, missing] = ownEngine(id, which);
            tc.verifyEmpty(missing, strjoin([{''}, {missing.id}]));
            tc.verifyEmpty(reg.conflicts());
            tc.verifyEqual(reg.value('engine_id'), 'custom');
        end

        function testASmallFastEngineGetsAReasonInsteadOfADesign(tc)
            % 90 kW from 80,000 rpm, ratio 35: with one stage and branches the teeth run faster than
            % their limit, and with two planetary stages the planet bearings of the first last a few
            % hours of the 3000 between two overhauls of this engine. The app offers no design and
            % names both limits
            res = gbd.run(ownEngine('tpr90', 'all'));
            tc.verifyFalse(res.ok);
            M1 = regexp(res.message_en, 'M1: [^\n]*', 'match', 'once');
            tc.verifySubstring(M1, 'pitch line speed');
            tc.verifySubstring(M1, 'at most 200 m/s');
            M2 = regexp(res.message_en, 'M2: [^\n]*', 'match', 'once');
            tc.verifySubstring(M2, 'the life of the planet bearing');
            tc.verifySubstring(M2, 'at least 3,000 h');
        end

        function testWhatIsLeftOutIsAskedFor(tc, id)
            % each input without a starting value, left out alone: it is named in both languages, with
            % what it is and where one finds it
            [~, ~, T] = ownEngine(id, 'asked');
            D = gbd.params.definitions();
            blank = {D(cellfun(@isempty, {D.default})).id};
            asked = intersect(cellstr(T.param), blank);
            tc.verifyTrue(all(ismember({'P_TO_kW', 'n_out_rpm', 'n_prop_rpm', 'D_prop_m'}, asked)));
            for p = reshape(asked, 1, [])
                [~, missing] = ownEngine(id, 'asked', p{1});
                k = strcmp({missing.id}, p{1});
                tc.verifyTrue(any(k), sprintf('%s: %s is not asked for', id, p{1}));
                for m = missing(k)
                    tc.verifyNotEmpty(m.label_tr, p{1});
                    tc.verifyNotEmpty(m.label_en, p{1});
                    tc.verifyNotEmpty(m.why_tr, p{1});
                    tc.verifyNotEmpty(m.why_en, p{1});
                end
            end
        end

        function testThePartsHoldEveryStep(tc)
            S = ownSteps();
            P = cellfun(@(p) stepsOf(p, tc.LONG), tc.part, 'UniformOutput', false);
            seen = setdiff([P{:}], 'design');
            tc.verifyEqual(seen, setdiff({S.id}, [tc.LONG, {'design'}]));
            tc.verifyEqual(numel([P{:}]), numel(seen) + numel(P), 'a step stands in two parts');
        end

        function testEveryStep(tc, id, part)
            % the design with everything published goes through the steps of the app
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            S = ownSteps();
            S = S(ismember({S.id}, stepsOf(part, tc.LONG)));
            M = gbd.accept.run({id}, struct('Steps', S, 'folder', folder, ...
                'InputsOf', @(e) ownEngine(e, 'all')));
            tc.assertNumElements(M.rows, 1);
            R = M.rows.results;
            for r = R
                tc.verifyFalse(any(strcmp(r.state, {'error', 'absent'})), ...
                    sprintf('%s: %s %s', r.step, r.reason_en, r.where));
                if ~strcmp(r.state, 'ok')
                    tc.verifyNotEmpty(r.reason_tr, r.step);
                    tc.verifyNotEmpty(r.reason_en, r.step);
                end
                tc.verifyTrue(all(cellfun(@isfile, r.files)), r.step);
            end
            state = @(s) R(strcmp({R.step}, s)).state;
            must = struct('drawings', {{'design', 'cad.bom', 'cad.scripts', 'cad.drawings', 'production.plan'}}, ...
                'papers', {{'design', 'report.design', 'report.excel', 'report.package', 'own.recompute', 'own.reopen'}}, ...
                'rest', {{'design', 'own.agb'}});
            for s = must.(part)
                tc.verifyTrue(any(strcmp(state(s{1}), {'ok', 'finding'})), s{1});
            end
            if strcmp(part, 'papers')
                tc.verifyEqual(state('own.reopen'), 'ok');
            end
        end
    end
end

function ids = stepsOf(part, long)
% the steps of one part in their order; the design stands in each
S = ownSteps();
ids = setdiff({S.id}, long, 'stable');
drawings = startsWith(ids, {'cad.', 'production.'});
papers = startsWith(ids, 'report.') | ismember(ids, {'own.recompute', 'own.reopen'});
in = struct('drawings', drawings, 'papers', papers, 'rest', ~drawings & ~papers);
ids = ids(in.(part) | strcmp(ids, 'design'));
end
