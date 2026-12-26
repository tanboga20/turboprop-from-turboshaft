classdef ReadsTest < matlab.unittest.TestCase
    % The inputs that write down what is read of them (gbd.calc.shared.Reads), and the results that are kept with
    % these inputs alone (gbd.calc.shared.remember).

    properties
        S = struct('a', 1, 'b', 'two', 'c', [3 4 5], 'deep', struct('x', 1, 'y', {{1, 'z'}}))
    end

    methods (TestMethodSetup)
        function forget(tc)
            clear(which('gbd.calc.shared.remember'));
            gbd.calc.shared.recording(true);
            tc.addTeardown(@() gbd.calc.shared.recording(true));
        end
    end

    methods (Test)
        function testItStandsForTheStruct(tc)
            S = tc.S; %#ok<PROP>
            R = gbd.calc.shared.Reads.of(S); %#ok<PROP>
            tc.verifyClass(R, 'gbd.calc.shared.Reads');
            tc.verifyEqual({R.a, R.b, R.c(2), R.c(end), R.deep.x, R.deep.y{2}, R.('b')}, {1, 'two', 4, 5, 1, 'z', 'two'});
            tc.verifyEqual([R.a, R.c], [1 3 4 5]);
            tc.verifyTrue(isstruct(R) && isscalar(R) && ~isempty(R));
            tc.verifyTrue(isfield(R, 'a'));
            tc.verifyFalse(isfield(R, 'no'));
            tc.verifyEqual(isfield(R, {'a', 'no'}), [true false]);
            tc.verifyEqual(fieldnames(R), fieldnames(S)); %#ok<PROP>
            tc.verifyEqual(struct(R), S); %#ok<PROP>
            tc.verifyError(@() R.no, 'MATLAB:nonExistentField');
            tc.verifyError(@() rmfield(R, 'no'), 'MATLAB:rmfield:InvalidFieldname');
            % given and taken away, in a copy
            Q = R;
            [Q.a, Q.new] = deal(7, 'n');
            Q.deep.x = 9;
            Q.more.k = 2;
            Q = rmfield(Q, 'c');
            T = S; %#ok<PROP>
            [T.a, T.new] = deal(7, 'n');
            T.deep.x = 9;
            T.more.k = 2;
            T = rmfield(T, 'c');
            tc.verifyEqual(struct(Q), T);
            tc.verifyEqual(struct(R), S); %#ok<PROP>
            % inside others
            X = struct('params', R, 'k', 1);
            tc.verifyEqual(X.params.c(1), 3);
            tc.verifyEqual(cellfun(@(f) numel(R.(f)), {'a', 'b', 'c'}), [1 3 3]);
        end

        function testItWritesDownWhatIsRead(tc)
            R = gbd.calc.shared.Reads(tc.S);
            tc.verifyEmpty(readNames(R));
            Q = R;
            Q.a;
            tc.verifyEqual(readNames(R), {'a'});            % the copies share the log
            isfield(R, 'nothing');
            Q.deep.x;
            tc.verifyEqual(readNames(R), {'a', 'nothing', 'deep'});
            fieldnames(R);
            tc.verifyEqual(readNames(R), {'a', 'nothing', 'deep', 'names__'});
            struct(R);
            tc.verifyEqual(readNames(R), {'a', 'nothing', 'deep', 'names__', 'all__'});
        end

        function testCopiesAreComparedWithoutReading(tc)
            R = gbd.calc.shared.Reads(tc.S);
            Q = R;
            tc.verifyTrue(isequaln(R, Q));
            tc.verifyEmpty(readNames(R));
            Q.a = 1;                                        % the same value again
            tc.verifyTrue(isequaln(R, Q));
            Q.a = 2;
            tc.verifyFalse(isequaln(R, Q));
            tc.verifyEqual(readNames(R), {'a'});
            tc.verifyFalse(isequaln(R, rmfield(R, 'b')));   % whatever b is
            tc.verifyTrue(isequaln(rmfield(R, 'b'), rmfield(R, 'b')));
            tc.verifyEqual(readNames(R), {'a', 'names__'});
            tc.verifyTrue(isequaln(R, gbd.calc.shared.Reads(tc.S)));
            tc.verifyTrue(any(strcmp(readNames(R), 'all__')), 'other inputs: all of them count');
        end

        function testOnlyWhatWasReadHasToBeTheSame(tc)
            n = 0;
            f = @(S) gbd.calc.shared.remember('reads_test', {'k', S}, @() work(S)); %#ok<PROP>
            tc.verifyEqual(f(with('a', 1)), 10);
            tc.verifyEqual(f(with('b', 'other')), 10);      % b was not read
            tc.verifyEqual(n, 1);
            tc.verifyEqual(f(with('a', 2)), 20);
            tc.verifyEqual(n, 2);
            tc.verifyEqual(f(with('c', [])), 10);           % the first one is still there
            tc.verifyEqual(n, 2);
            tc.verifyEqual(f(with('switch_on', 1)), 11);    % only asked for, and now it is there
            tc.verifyEqual(n, 3);
            gbd.calc.shared.recording(false);
            tc.verifyEqual(f(with('b', 'other')), 10);
            tc.verifyEqual(f(with('b', 'third')), 10);
            tc.verifyEqual(n, 5, 'without the recording every input counts');
            T = gbd.calc.shared.remember();
            tc.verifyEqual({T.kind, T.known, T.made}, {'reads_test', 2, 5});

            function x = work(S)
                n = n + 1;
                x = 10 * S.a + isfield(S, 'switch_on');
            end

            function S = with(name, x)
                S = tc.S;
                S.(name) = x;
                S = gbd.calc.shared.Reads.of(S);
            end
        end

        function testWhoAsksHasReadItToo(tc)
            % A step inside another: found again, it still tells the outer one what it depends on.
            [inner, outer] = deal(0);
            tc.verifyEqual(ask(tc.S), 3);
            S = tc.S; %#ok<PROP>
            S.b = 'other'; %#ok<PROP>
            clearOuter();
            tc.verifyEqual(ask(S), 3); %#ok<PROP>           % the inner result is known, the outer one made
            tc.verifyEqual([inner outer], [1 2]);
            S.a = 2; %#ok<PROP>
            tc.verifyEqual(ask(S), 4, 'the outer result depends on a through the inner one'); %#ok<PROP>
            tc.verifyEqual([inner outer], [2 3]);

            function x = ask(S)
                R = gbd.calc.shared.Reads.of(S);
                x = gbd.calc.shared.remember('reads_outer', {R}, @() out(R), 1);
            end

            function x = out(R)
                outer = outer + 1;
                x = 2 + gbd.calc.shared.remember('reads_inner', {R}, @() in(R));
            end

            function x = in(R)
                inner = inner + 1;
                x = R.a;
            end

            function clearOuter()
                Z = gbd.calc.shared.Reads.of(struct('a', 100));
                gbd.calc.shared.remember('reads_outer', {Z}, @() Z.a, 1);
            end
        end

        function testAResultThatHoldsTheInputsIsNotKept(tc)
            n = 0;
            for how = {@(R) struct('p', {R}), @(R) {1, {R}}, @(R) @() R.a}
                R = gbd.calc.shared.Reads(tc.S);
                n = 0;
                for k = 1:2
                    gbd.calc.shared.remember('reads_leak', {R}, @() count(how{1}(R)));
                end
                tc.verifyEqual(n, 2, func2str(how{1}));
            end
            long = num2cell(1:50);
            long(:) = {{1}};
            tc.verifyFalse(gbd.calc.shared.Reads.isIn({long, {}, struct('x', {}), struct('y', {1, 2}), @sin}));
            long{50} = R;
            tc.verifyTrue(gbd.calc.shared.Reads.isIn(struct('x', {long})));

            function x = count(x)
                n = n + 1;
            end
        end
    end
end
