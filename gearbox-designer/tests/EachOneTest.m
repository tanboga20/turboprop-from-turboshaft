classdef EachOneTest < matlab.unittest.TestCase
    % The arrangements of a run need nothing of each other (gbd.arch.eachOne): the results are the same in every
    % order, and next to each other as one after the other. The T56 has two of them.

    properties
        S                       % its inputs
        One                     % the run with one after the other
        Words = cell(0, 3)      % what it told
    end

    methods (TestClassSetup)
        function oneAfterTheOther(tc)
            tc.S = gbd.accept.inputsOf('t56_a1');
            gbd.calc.shared.inThreads(1);
            tc.One = gbd.run(tc.S, 'Progress', @(varargin) note(tc, varargin));
            tc.assertTrue(tc.One.ok, tc.One.message_en);
            tc.assertGreaterThan(nnz(strcmp({tc.One.candidates.status}, 'ranked')), 1);
        end
    end

    methods (TestMethodTeardown)
        function release(~)
            gbd.calc.shared.inThreads([]);
        end
    end

    methods (Test)
        function testEachIsNamedOnce(tc)
            names = tc.Words(~startsWith(tc.Words(:, 1), {'width_', 'weigh_'}), :);
            c = tc.One.candidates(ismember({tc.One.candidates.status}, {'ranked', 'failed'}));
            n = numel(c);
            tc.verifyEqual(sort(names(:, 1)), sort({c.code}'));   % the result has the lightest first
            tc.verifyEqual(names(:, 2:3), [num2cell((1:n)'), repmat({n}, n, 1)]);
            for code = {c.code}
                tc.verifyTrue(all(ismember({['width_' code{1}], ['weigh_' code{1}]}, tc.Words(:, 1))), code{1});
            end
        end

        function testEveryOrderGivesTheSame(tc)
            forget();
            gbd.calc.shared.inThreads(1);
            r = gbd.run(tc.S, 'Catalog', flip(gbd.arch.catalog()));
            tc.assertTrue(r.ok, r.message_en);
            tc.verifyEqual(r.arch, tc.One.arch);
            sameCandidates(tc, r);
        end

        function testNextToEachOther(tc)
            tc.assumeGreaterThan(backgroundPool().NumWorkers, 1, 'a licence of the Parallel Computing Toolbox is needed');
            forget();
            gbd.calc.shared.inThreads(2);
            said = {};
            r = gbd.run(tc.S, 'Progress', @(code, varargin) hear(code));
            tc.assertTrue(r.ok, r.message_en);
            sameCandidates(tc, r);
            tc.verifyTrue(isequaln(rmfield(r, 'catalog'), rmfield(tc.One, 'catalog')), 'the same result, bit for bit');
            tc.verifyEqual(unique(said), unique(tc.Words(:, 1))');
            said = {};                                  % the widths are kept here: none is searched again
            r = gbd.run(tc.S, 'Progress', @(code, varargin) hear(code));
            tc.verifyFalse(any(startsWith(said, 'width_')), strjoin(unique(said)));
            sameCandidates(tc, r);

            function hear(code)
                said{end + 1} = code;
            end
        end

        function testAnErrorOfProgressStopsAll(tc)
            gbd.calc.shared.inThreads(1);
            last = tc.One.candidates(find(strcmp({tc.One.candidates.status}, 'ranked'), 1, 'last')).code;
            for word = {last, ['weigh_' last]}
                r = gbd.run(tc.S, 'Progress', @(code, varargin) stop(code, word{1}));
                tc.verifyFalse(r.ok);
                tc.verifyEqual(r.message_en, 'Unexpected error: closed');
                tc.verifyFalse(any(strcmp({r.candidates.status}, 'ranked')), word{1});
            end
        end

        function testWhenItSuits(tc)
            C = gbd.arch.catalog();
            C = C(ismember({C.code}, {tc.One.candidates(strcmp({tc.One.candidates.status}, 'ranked')).code}));
            own = tc.One.params;
            tc.verifyTrue(gbd.arch.eachOne(C, own));
            tc.verifyFalse(gbd.arch.eachOne(C(1), own), 'one alone');
            all_ = own;
            all_.goal_proof = 'complete';
            tc.verifyFalse(gbd.arch.eachOne(C, all_), 'the complete proof goes from one to the next');
            wide = own;
            wide.face_width_ratio = 0.8;
            tc.verifyFalse(gbd.arch.eachOne(C, wide), 'the user gave the face width');
        end
    end
end

function note(tc, word)
tc.Words(end + 1, :) = word;
end

function stop(code, at)
if strcmp(code, at)
    error('test:closed', 'closed');
end
end

function forget()
% What was calculated before is calculated again.
clear functions %#ok<CLFUNC>
end

function sameCandidates(tc, r)
for c = tc.One.candidates
    d = r.candidates(strcmp({r.candidates.code}, c.code));
    tc.verifyEqual(d.status, c.status, c.code);
    tc.verifyEqual(d.mass, c.mass, c.code);
    if strcmp(c.status, 'ranked')
        tc.verifyTrue(isequaln(d.R.best, c.R.best) && isequaln(d.R.weighed, c.R.weighed), c.code);
    end
end
end
