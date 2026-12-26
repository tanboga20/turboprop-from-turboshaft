classdef SettledDesignTest < matlab.unittest.TestCase
    % A settled design in a project file (gbd.size.written, gbd.size.rebuild): it comes back as it was.

    properties (TestParameter)
        code = {'M0', 'M1', 'M2', 'M3', 'M4'}
        found = struct('better', 50, 'nothing_better', 0)       % how much heavier the goal may make it [%]
    end

    methods (Test)
        function testComesBackFromTheProjectFile(tc, code)
            % every mass, grade, bearing, seat, tooth and liner, and the reasons the settling had found
            shown = gbd.size.settle(designCase(code));
            file = throughFile(struct('choice', shown.choice, 'settled', gbd.size.written(shown)));
            choice = [];
            if isfield(file, 'choice')
                choice = file.choice;
            end
            [~] = gbd.calc.shared.remember('with_running', {}, @() 0, 1);   % nothing the settling kept helps
            back = gbd.size.rebuild(shown.params, choice, file.settled);
            tc.assertTrue(back.ok, back.message_en);
            tc.verifyEqual(back.R.best.mass, shown.R.best.mass, 'RelTol', 1e-12);
            tc.verifyEqual(back.R.sized.running, shown.R.sized.running, 'RelTol', 1e-9);
            tc.verifyEqual(partsOf(back), partsOf(shown), 'RelTol', 1e-9);
            tc.verifyEqual({back.candidates.status}, {shown.candidates.status});
            for f = {'searched', 'teeth', 'hot', 'planets'}
                filled = @(res) isfield(res.R.sized, f{1}) && ~isempty(res.R.sized.(f{1}));
                tc.verifyEqual(filled(back), filled(shown), f{1});
            end
            tc.verifyEqual(gbd.size.written(back), gbd.size.written(shown), 'RelTol', 1e-12);
        end

        function testDesignOfAGoalComesBack(tc, found)
            % the smallest loss for a library engine, from the project file and from the script: the
            % same teeth, module and mass, whether the goal found a better design or shows the
            % lightest one, which is all it can find when nothing heavier is allowed
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'pt6a_1971');
            reg.set('objective', 'efficiency');
            reg.set('goal_mass_pct', found);
            shown = gbd.size.run(reg);
            tc.assertTrue(shown.ok, shown.message_en);
            tc.verifyEqual(shown.goal.designs(1).is_reference, found == 0);
            tc.verifyEqual(isempty(shown.choice), found == 0);
            w = gbd.size.written(shown);
            choice = [];
            file = throughFile(struct('choice', shown.choice, 'settled', w));
            if isfield(file, 'choice')
                choice = file.choice;
            end
            searches = 0;
            back = gbd.size.rebuild(shown.params, choice, file.settled, [], {}, @counted);
            tc.verifyEqual(searches, 1);                            % what was written fits: no second search
            script = fullfile(tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder, 'goal_design.m');
            gbd.report.writeScript(shown, script);
            for again = {back, resultOf(script)}
                tc.assertTrue(again{1}.ok, again{1}.message_en);
                v = gbd.size.written(again{1});
                tc.verifyEqual({v.arch, v.teeth, v.stage, v.grades}, {w.arch, w.teeth, w.stage, w.grades});
                tc.verifyEqual(v.mass_kg, w.mass_kg, 'RelTol', 1e-9);
                tc.verifyEqual(again{1}.params.objective, 'efficiency');
                tc.verifyEmpty(again{1}.goal);                      % the goal was not searched for again
                tc.verifyEqual(isempty(again{1}.choice), found == 0);
                tc.verifyEqual(isfield(v, 'goal'), found == 0);     % saved again it stays quick
                a = gbd.goal.held(again{1});
                b = gbd.goal.held(shown);
                tc.verifyEqual({a.arch, a.teeth, a.goal}, {b.arch, b.teeth, b.goal});
            end
            function res = counted(varargin)
                searches = searches + ~any(cellfun(@(x) isequal(x, 'Keep'), varargin));
                res = gbd.run(varargin{:});
            end
        end

        function testGoalIsSearchedWithoutItsRecord(tc)
            % the search is left out only for a record of this goal and this allowance: not for a
            % project of an earlier version, nor after the allowance was changed
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'pt6a_1971');
            reg.set('objective', 'efficiency');
            reg.set('goal_mass_pct', 0);
            S = reg.toStruct();
            w = struct('inputs', gbd.fea.sha256(jsonencode(gbd.arch.inputTexts(S))), 'arch', 'M2', 'teeth', [], 'stage', [], ...
                'mass_kg', 1, 'least', struct('arch', 'M2'), 'grades', struct(), 'told', struct(), 'goal', struct('id', 'efficiency', 'mass_pct', 0));
            other = S;
            other.goal_mass_pct = 5;
            asked = {};
            gbd.size.rebuild(S, [], w, [], {}, @noted);
            tc.verifyEqual(asked, {false, true});                   % then, as nothing came out of it, the search
            asked = {};
            gbd.size.rebuild(S, [], rmfield(w, 'goal'), [], {}, @noted);
            tc.verifyEqual(asked, {true, true});
            asked = {};
            gbd.size.rebuild(other, [], w, [], {}, @noted);
            tc.verifyEqual(asked, {true});
            function res = noted(varargin)
                at = find(cellfun(@(x) isequal(x, 'SearchGoal'), varargin), 1);
                asked{end + 1} = isempty(at) || varargin{at + 1};
                res = struct('ok', false);
            end
        end

        function testEveryReasonIsKept(tc)
            % all four reasons are written, and a chosen design comes back beside its record
            told = struct('searched', 81.6, 'planets', struct('L10_h', [900 4200]), 'teeth', struct('cause', 'hot_mass', 'proven', true), ...
                'hot', struct('from', 81.6, 'to', 82.3, 'tried', 3));
            res = designCase('M1');
            res.R.sized = struct('least', struct('arch', 'M1'));
            for f = reshape(fieldnames(told), 1, [])
                res.R.sized.(f{1}) = told.(f{1});
            end
            w = gbd.size.written(res);
            tc.verifyEqual(w.told, told);
            tc.verifyTrue(gbd.size.isWritten(gbd.results.unpack(gbd.results.pack('key', res, [], 1)), w));   % a stored result, too
            tc.verifyFalse(gbd.size.isWritten(res, setfield(w, 'mass_kg', 1.01 * w.mass_kg)) || gbd.size.isWritten(res, [])); %#ok<SFLD>
            choice = gbd.arch.choice(res, res.R.best, '');
            file = throughFile(struct('choice', choice, 'settled', w));
            tc.verifyEqual(file.settled, w, 'RelTol', 1e-12);
            tc.verifyEqual(file.choice.teeth, choice.teeth);
        end

        function testTheListOfTheArrangementsIsSettledToo(tc)
            % T56 with the arrangement and the axis left free. The search finds the lightest design in M2, and
            % its planet bearings do not last at their temperature. The list then has the design shown first and
            % M2 without a place and with its reason. The others have the masses of their temperatures.
            % The project file brings the same list back without a search.
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 't56_a1');
            for x = {'architecture', 'axis_layout', 'prop_rotation'; 'auto', 'any', 'any'}
                reg.set(x{:});
            end
            reg.set('offset_min_mm', NaN);
            first = gbd.run(reg);
            tc.assertEqual(first.arch, 'M2');
            shown = gbd.size.settle(first);
            settledList(tc, shown, 't56');
            c = shown.candidates(strcmp({shown.candidates.code}, 'M2'));
            tc.verifyEqual({shown.arch, shown.mode, c.status}, {'M1', 'auto', 'failed'});
            tc.verifyEqual(shown.trace(end).id, 'arch.select');
            tc.verifyEqual(nnz(strcmp({shown.trace.id}, 'arch.select')), 1);
            v = shown.trace(end).outputs;
            tc.verifyEqual(v.value{strcmp(v.name, 'm_total,M1')}, gbd.arch.massOf(shown.R.best), 'AbsTol', 1e-9);
            searches = 0;
            file = throughFile(struct('choice', shown.choice, 'settled', gbd.size.written(shown)));
            back = gbd.size.rebuild(shown.params, file.choice, file.settled, [], {}, @counted);
            tc.verifyEqual(searches, 0);
            tc.verifyEqual({back.arch, back.mode}, {shown.arch, shown.mode});
            for f = {'code', 'status', 'rank', 'reason_tr', 'reason_en'}
                tc.verifyEqual({back.candidates.(f{1})}, {shown.candidates.(f{1})}, f{1});
            end
            tc.verifyEqual([back.candidates.mass], [shown.candidates.mass], 'RelTol', 1e-9);
            tc.verifyEqual(gbd.size.written(back), gbd.size.written(shown), 'RelTol', 1e-12);
            function res = counted(varargin)
                searches = searches + ~any(cellfun(@(x) isequal(x, 'Choice'), varargin));
                res = gbd.run(varargin{:});
            end
        end

        function testItSaysWhichOthersWereSettled(tc)
            % the design with its own needs, or another one, and how many others were calculated or not
            t = struct('cause', 'hot_own', 'value', 137.081, 'limit', 136.429, 'from', struct('mass', 137.081), ...
                'to', struct('mass', 136.429), 'proven', false);
            hot = struct('from', 126.129, 'to', 137.081, 'tried', 3, 'rest', 2, 'taken', true);
            [~, ~, own] = gbd.size.heatSentences(struct('teeth', t, 'hot', hot, 'running', [], 'scuffing', []), 'en');
            tc.verifyNumElements(own, 3);
            tc.verifySubstring(own{1}, '137.1 kg. With its own needs it is 136.4 kg');
            tc.verifySubstring(own{2}, 'also calculated 3 designs');
            tc.verifySubstring(own{3}, '2 designs were not calculated');
            hot.rest = 0;
            [~, ~, all3] = gbd.size.heatSentences(struct('teeth', t, 'hot', hot, 'running', [], 'scuffing', []), 'en');
            tc.verifyEqual(all3(1:2), own(1:2));
            tc.verifySubstring(all3{3}, 'not proved');
            hot.rest = 2;
            t.cause = 'hot_mass';
            [~, ~, other] = gbd.size.heatSentences(struct('teeth', t, 'hot', hot, 'running', [], 'scuffing', []), 'tr');
            tc.verifyNumElements(other, 3);
            tc.verifySubstring(other{2}, '136 kg');
            hot.taken = false;                              % the design of the search stays
            [~, ~, none] = gbd.size.heatSentences(struct('hot', hot, 'running', [], 'scuffing', []), 'en');
            tc.verifyEqual(none, own(2:3));
        end

        function testOutOfDate(tc)
            % with another input, or when no such design comes out any more, the design is searched as usual
            w = struct('inputs', 'of other inputs', 'arch', 'M1', 'teeth', struct('z1', 20), 'stage', struct('mn', 4, 'psi', 0.8), ...
                'mass_kg', 80, 'least', struct('arch', 'M1', 'prop', [130 2000 24000]), 'grades', struct('gear', 'AMS6265'), ...
                'told', struct());
            reg = gbd.params.Registry();
            tc.verifyEqual(asked(reg, w), {{'Choice'}});
            w.inputs = gbd.fea.sha256(jsonencode(gbd.arch.inputTexts(reg.toStruct())));
            tc.verifyEqual(asked(reg, w), {{'Choice', 'Grades', 'LeastBore'}, {'Choice'}});
            w.least = struct('arch', 'M1');
            tc.verifyEqual(asked(reg, w), {{'Choice', 'Grades'}, {'Choice'}});
        end

        function testNothingToWrite(tc)
            % a design that was not settled, and no design
            tc.verifyEmpty(gbd.size.written([]));
            tc.verifyEmpty(gbd.size.written(designCase('M1')));
        end
    end
end

function names = asked(reg, w)
% The options of each run gbd.size.rebuild asks for, when none of them gives a design.
names = {};
gbd.size.rebuild(reg, [], w, [], {}, @run);
    function res = run(~, varargin)
        names{end + 1} = varargin(1:2:end);
        res = struct('ok', false);
    end
end

function res = resultOf(file)
% The variable res of a written script, run in its own workspace.
run(file);
end

function design = throughFile(design)
% The fields of the design as a project file gives them back.
P = struct('schema', 'rgbproj', 'version', 2, 'units', 'SI-mm', 'language', 'tr', 'design', design, ...
    'tools', containers.Map('KeyType', 'char', 'ValueType', 'any'), 'ui', struct('lastTool', ''));
P.design.inputs = struct();
P = gbd.project.decode(gbd.project.encode(P));
design = P.design;
end

function s = partsOf(res)
% What the parts of a design are: the grades, and per part its material, bearing and mass; the liners.
P = gbd.cad.partPlan(res);
s = struct('grades', {structfun(@(x) {x.grade}, res.materials)}, 'id', {{P.parts.id}}, 'material', {{P.parts.material}}, ...
    'grade', {{P.parts.grade}}, 'bearing', {{P.parts.bearing}}, 'kg', [P.parts.mass_kg], 'liners', P.layout.liners);
end
