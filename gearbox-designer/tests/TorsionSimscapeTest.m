classdef TorsionSimscapeTest < matlab.unittest.TestCase
    %TORSIONSIMSCAPETEST The second method of the torsional dynamics tool, Simscape Driveline:
    %   the largest torques of both events against the page's method, in every link of a
    %   drive train; backlash against a separate integration; the stored models; what the page
    %   says without the toolboxes or after a run that failed; and the program built from a
    %   model for the compiled app (its results, its time limit, no network port).
    %   Tests that need the toolboxes are skipped without them, those of the program
    %   without the programs (make_simscape_models('programs') on a computer with
    %   Simulink Coder).

    methods (TestMethodTeardown)
        function release(~)
            gbd.calc.shared.toolbox('simscape', []);
        end
    end

    methods (Test)

        function testStoredForms(tc)
            % the default train of the page has a form, found in any order of its links;
            % another train has none (those of the architectures: TorsionCalcTest); every
            % form has its stored model
            [~, L] = defaultChain();
            [F, rows] = gbd.calc.torsion.simscapeForms(L(end:-1:1, :));
            tc.assertNumElements(F, 1);
            tc.verifyEqual(F.name, 'torsion_M1_accessory');
            tc.verifyEqual(rows, (height(L):-1:1)');
            tc.verifyEmpty(gbd.calc.torsion.simscapeForms(L(1:end - 1, :)));
            for f = gbd.calc.torsion.simscapeForms()
                tc.verifyTrue(isfile(modelFile(f.name)), f.name);
            end
        end

        function testUndampedPeakMatches(tc)
            % the page with the design of M1 and M2: the propeller shaft's largest torque by
            % both methods, at most 1 % apart, and the rows and the drawing of the second
            needToolbox(tc);
            S = gbd.calc.torsion.spec();
            for arch = {'M1', 'M2'}
                in = gbd.calc.defaults(S);
                sets = gbd.calc.torsion.designSets(designCase(arch{1}));
                for f = fieldnames(sets.values)'
                    in.(f{1}) = sets.values.(f{1});
                end
                if strcmp(in.torsion_engine, 'own')        % a turbine and its line for it
                    p = gbd.calc.torsion.inputLine();
                    in.rotors.J_kgm2(1:2) = [p.J_PT_kgm2; p.J_hub_kgm2];
                    in.links.k(1) = p.k_input_Nmrad;
                    [in.nlo_pct, in.nhi_pct, in.tstop_s] = deal(90, 101, 0.22);
                end
                in.compare = 'simscape';
                out = gbd.calc.torsion.compute(in);
                gbd.calc.validateOut(out, S);
                c = checkOf(out, 'simscape_difference');
                tc.verifyEqual(c.state, 'pass', [arch{1} ': ' c.reason_en]);
                tc.verifyLessThan(c.value, 1, arch{1});
                tc.verifyGreaterThan(rowValue(out, 'sim_stop'), 0, arch{1});
                tc.verifyGreaterThan(rowValue(out, 'gap_mesh_stop'), 1, arch{1});
                tc.verifyNumElements(out.figures, 5, arch{1});
            end
        end

        function testEveryLinkMatches(tc)
            % the default train, its links in another order than the model's: the torque of
            % every link over the time by both methods; without an event it stays at rest
            needToolbox(tc);
            [m, L] = defaultChain();
            order = [3 1 2, height(L):-1:4];
            L = L(order, :);
            [m.A, m.k, m.arm] = deal(m.A(order, :), m.k(order), m.arm(order));
            stop = gbd.calc.torsion.stopResponse(m, 2000, 0.05, 0);
            step = gbd.calc.torsion.stepResponse(m, 400, 1.5, 0.02, 0);
            run = struct('event', {'stop', 'step', 'step'}, 'w0', 2000, 'T0', {0, 400, 400}, 'factor', {1, 1.5, 1}, ...
                't1', {0.05, 0.02, 0.02}, 'zeta', 0, 'gap_mm', 0, 't_end', {0.08, 0.08, 0.02});
            r = gbd.calc.torsion.simscapeRun(m, L, run);
            tc.assertTrue(r.ok, strjoin(r.reason, ' '));
            own = {stop, step};
            for k = 1:2
                t = linspace(0, 0.08, 400);
                a = interp1(own{k}.t, own{k}.T', t)';
                b = interp1(r.runs(k).t, r.runs(k).T', t)';
                tc.verifyLessThan(max(abs(a - b), [], 2), 0.02 * max(max(abs(a), [], 2), 1), run(k).event);
            end
            tc.verifyEqual(r.runs(3).T, repmat(step.start, 1, numel(r.runs(3).t)), 'AbsTol', 1e-3 * max(abs(step.start)));
        end

        function testEveryForm(tc)
            % the stored model of every form, and its program where there is one, with a drive
            % train of plain numbers: the undamped stop as the page's method has it
            needToolbox(tc);
            for f = gbd.calc.torsion.simscapeForms()
                [m, L] = plainChain(f.links);
                stop = gbd.calc.torsion.stopResponse(m, 1000, 0.02, 0);
                run = struct('event', 'stop', 'w0', 1000, 'T0', 0, 'factor', 1, 't1', 0.02, 'zeta', 0, ...
                    'gap_mm', 0, 't_end', 0.03);
                own = max(abs(stop.T(:, stop.t <= 0.03)), [], 2);
                by = {'model', 'program'};
                for k = 1:1 + isfile([programFile(f.name) '.exe'])
                    what = [f.name ', ' by{k}];
                    r = gbd.calc.torsion.simscapeRun(m, L, run, by{k});
                    tc.assertTrue(r.ok, [what ': ' strjoin(r.reason, ' ')]);
                    tc.verifyEqual(r.runs.peak(end), own(end), 'RelTol', 0.01, what);
                    tc.verifyLessThan(abs(r.runs.peak - own), 0.03 * max(own), what);
                end
            end
        end

        function testBacklashRun(tc)
            % a pair of gears, a train without a stored model: with a backlash the torque
            % follows a separate integration of the same two masses and one spring that acts
            % outside its dead band; a backlash of zero gives the linear result
            needToolbox(tc);
            [J1, J2, k, r1, r2] = deal(0.02, 0.5, 2e8, 0.03, 0.09);
            L = table({'mesh1'}, {'external'}, 1, 2, 0, k, 1000 * r1, 1000 * r2, 'VariableNames', ...
                {'name', 'kind', 'i', 'j', 'carrier', 'k', 'rb_i_mm', 'rb_j_mm'});
            R = table({'turbine'; 'propeller'}, [J1; J2], 'VariableNames', {'name', 'J_kgm2'});
            m = gbd.calc.torsion.assemble(R, L);
            [T0, w0, t1] = deal(50, 500, 0.02);
            run = struct('event', 'stop', 'w0', w0, 'T0', T0, 'factor', 1, 't1', t1, 'zeta', 0, ...
                'gap_mm', {0, 0.2}, 't_end', 0.03);
            r = gbd.calc.torsion.simscapeRun(m, L, run);
            tc.assertTrue(r.ok, strjoin(r.reason, ' '));
            % the stretch x of the spring and its rate, the turbine at a prescribed speed
            for q = 1:2
                gap = run(q).gap_mm / 1000;
                force = @(x) k * (max(x, 0) + min(x + gap, 0));
                air = @(t) T0 * r2 / r1 * max(1 - t / t1, 0)^2;
                rate = @(t, y) [y(2); -r1 * w0 / t1 * (t < t1) - r2 * (r2 * force(y(1)) - air(t)) / J2];
                [t, y] = ode45(rate, [0 0.03], [T0 / r1 / k; 0], odeset('RelTol', 1e-9, 'AbsTol', 1e-13, 'MaxStep', 1e-5));
                T = r2 * force(y(:, 1)');
                tc.verifyEqual(interp1(r.runs(q).t, r.runs(q).T, t'), T, 'AbsTol', 0.02 * max(abs(T)));
                tc.verifyEqual(r.runs(q).peak, max(abs(T)), 'RelTol', 0.005);
            end
            tc.verifyGreaterThan(r.runs(2).apart, 0.01);
            tc.verifyLessThan(r.runs(1).apart, 0.001);
            % without the steady torque the run without backlash is the page's own stop
            run(1).T0 = 0;
            r = gbd.calc.torsion.simscapeRun(m, L, run(1));
            own = gbd.calc.torsion.stopResponse(m, w0, t1, 0);
            t = 0.001:0.001:0.03;
            tc.verifyEqual(interp1(r.runs.t, r.runs.T, t), interp1(own.t, own.T, t), 'AbsTol', 0.01 * own.peak);
        end

        function testBacklashFinding(tc)
            % a propeller shaft too thin for the stop: a finding of the second method too,
            % with its own warning, and the drawing in both languages
            needToolbox(tc);
            in = gbd.calc.defaults(gbd.calc.torsion.spec());
            [in.compare, in.dop_mm, in.dip_mm] = deal('simscape', 58, 40);
            out = gbd.calc.torsion.compute(in);
            c = checkOf(out, 'stop_backlash');
            tc.verifyEqual(c.state, 'finding', c.reason_en);
            w = warningsOn(out, 'tstop_s');
            tc.verifyEqual({w.code}, {'torsion_stop', 'torsion_backlash'});
            for draw = {@(ax) out.figures{end}(ax, 'tr'), @(ax) out.figures{end}(ax, 'en')}
                fig = figure('Visible', 'off');
                tc.addTeardown(@() close(fig));
                tc.verifyNotEmpty(draw{1}(axes(fig)));
            end
        end

        function testStoredModelsAreCurrent(tc)
            % the models in data/simscape are those simscapeModel builds today
            needToolbox(tc);
            for f = gbd.calc.torsion.simscapeForms()
                new = ['new_' f.name];
                gbd.calc.torsion.simscapeModel(new, f.links);
                load_system(modelFile(f.name));
                tc.addTeardown(@() bdclose({new, f.name}));
                tc.verifyEqual(contentOf(f.name), contentOf(new), f.name);
            end
        end

        function testWithoutTheToolbox(tc)
            % the page computes as without the comparison and names the product that is missing
            gbd.calc.shared.toolbox('simscape', [true true false]);
            S = gbd.calc.torsion.spec();
            in = gbd.calc.defaults(S);
            base = gbd.calc.torsion.compute(in);
            in.compare = 'simscape';
            out = gbd.calc.torsion.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual([out.rows.value], [base.rows.value]);
            tc.verifyEqual(numel(out.figures), numel(base.figures));
            for id = {'simscape_difference', 'stop_backlash'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated');
                tc.verifySubstring(c.reason_tr, 'Simscape Driveline');
                tc.verifySubstring(c.reason_en, 'Simscape Driveline');
            end
            tc.verifyNotEqual(out.headline.state, 'pass');
            % an input the comparison needs is named before the toolbox
            in.T1_Nm = [];
            c = checkOf(gbd.calc.torsion.compute(in), 'simscape_difference');
            tc.verifySubstring(c.reason_en, gbd.ui.str('torsion_in_T1_Nm', 'en'));
        end

        function testFailedRunSaysWhy(tc)
            % a model that cannot run (stiffnesses below zero) gives a reason, not an error
            needToolbox(tc);
            [m, L] = brokenChain();
            r = gbd.calc.torsion.simscapeRun(m, L, undamped());
            tc.verifyFalse(r.ok);
            tc.verifyNumElements(r.reason, 2);
            tc.verifyFalse(contains(r.reason{2}, {newline, '<a '}), r.reason{2});
            tc.verifyEmpty(find_system('SearchDepth', 0, 'Name', 'torsion_M1_accessory'));
        end

        function testTimeLimit(tc)
            % a run that takes too long ends without a result and says so, by the model and by
            % the program, which is not left running
            needToolbox(tc);
            [m, L] = defaultChain();
            run = undamped();
            run.t_end = 50;
            by = {'model', 'program'};
            for k = 1:1 + isfile([programFile('torsion_M1_accessory') '.exe'])
                clock = tic;
                r = gbd.calc.torsion.simscapeRun(m, L, run, by{k}, 3);
                tc.verifyLessThan(toc(clock), 600, by{k});    % not the 50 s of the shaft calculated to their end
                tc.verifyFalse(r.ok, by{k});
                tc.assertNumElements(r.reason, 2, by{k});
                tc.verifySubstring(r.reason{2}, '3 s', by{k});
            end
            left = System.Diagnostics.Process.GetProcessesByName('torsion_M1_accessory');
            tc.verifyEqual(double(left.Length), 0, 'the program still runs');
        end

        function testProgramGivesTheModelsResult(tc)
            needToolbox(tc);
            needProgram(tc);
            [m, L] = defaultChain();
            run = [oneRun(0), oneRun(0.1)];
            a = gbd.calc.torsion.simscapeRun(m, L, run, 'model');
            b = gbd.calc.torsion.simscapeRun(m, L, run, 'program');
            tc.assertTrue(a.ok && b.ok, strjoin([a.reason, b.reason], ' '));
            for k = 1:2
                tc.verifyEqual(b.runs(k).peak(end), a.runs(k).peak(end), 'RelTol', 1e-3);   % propeller shaft
                tc.verifyEqual(b.runs(k).peak, a.runs(k).peak, 'RelTol', 0.02);
            end
            [m, L] = brokenChain();
            r = gbd.calc.torsion.simscapeRun(m, L, undamped(), 'program');
            tc.verifyFalse(r.ok);
            tc.assertNumElements(r.reason, 2);
            tc.log(1, r.reason{2});
        end

        function testNoNetworkPort(tc)
            % the program over a long run: no port of its process listens or is connected
            needProgram(tc);
            file = programFile('torsion_M1_accessory');
            p = System.Diagnostics.Process();
            p.StartInfo.FileName = [file '.exe'];
            out = [tempname() '.mat'];
            tc.addTeardown(@() deleteIf(out));
            p.StartInfo.Arguments = sprintf('-tf 1e4 -o "%s"', out);
            p.StartInfo.UseShellExecute = false;
            p.StartInfo.CreateNoWindow = true;
            p.StartInfo.EnvironmentVariables.Item('PATH', [fullfile(matlabroot, 'bin', 'win64') ';' getenv('PATH')]);
            p.Start();
            tc.addTeardown(@() stopIf(p));
            seen = {};
            clock = tic;
            while toc(clock) < 4
                [~, said] = system(sprintf(['powershell -NoProfile -Command "@(Get-NetTCPConnection -OwningProcess %d ' ...
                    '-ErrorAction SilentlyContinue).Count + @(Get-NetUDPEndpoint -OwningProcess %d ' ...
                    '-ErrorAction SilentlyContinue).Count"'], p.Id, p.Id));
                seen{end + 1} = strtrim(said); %#ok<AGROW>
            end
            tc.verifyFalse(p.HasExited, 'the program ended before it could be watched');
            tc.verifyTrue(all(strcmp(seen, '0')), strjoin(seen, ' '));
        end
    end
end

function needToolbox(tc)
tc.assumeTrue(gbd.calc.shared.toolbox('simscape').ok, 'the toolboxes are needed');
end

function needProgram(tc)
tc.assumeTrue(isfile([programFile('torsion_M1_accessory') '.exe']), 'the programs are needed');
end

function [m, L] = defaultChain()
in = gbd.calc.defaults(gbd.calc.torsion.spec());
c = gbd.calc.torsion.readChain(in.rotors, in.links);
[m, L] = deal(c.model, c.links);
end

function [m, L] = plainChain(L)
% A drive train with the links L: light rotors between a turbine and a heavy propeller.
n = max([L.i; L.j; L.carrier]);
e = height(L);
[L.k, L.rb_i_mm, L.rb_j_mm] = deal(2e5 * ones(e, 1), zeros(e, 1), zeros(e, 1));
values = struct('external', [5e8 30 90], 'sun', [2e9 40 35], 'ring', [2e9 35 110]);
for q = find(~strcmp(L.kind, 'shaft'))'
    v = values.(L.kind{q});
    [L.k(q), L.rb_i_mm(q), L.rb_j_mm(q)] = deal(v(1), v(2), v(3));
end
J = 0.01 * ones(n, 1);
J([1 n]) = [0.08 10];
m = gbd.calc.torsion.assemble(table(J, 'VariableNames', {'J_kgm2'}), L);
end

function [m, L] = brokenChain()
[m, L] = defaultChain();
m.k = -m.k;
end

function run = undamped()
run = oneRun(0);
run.zeta = 0;
end

function run = oneRun(gap)
run = struct('event', 'stop', 'w0', 2000, 'T0', 400, 'factor', 1, 't1', 0.03, 'zeta', 0.02, 'gap_mm', gap, ...
    't_end', 0.05);
end

function f = modelFile(name)
f = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'simscape', [name '.slx']);
end

function f = programFile(name)
f = fullfile(fileparts(modelFile(name)), 'programs', name);
end

function c = contentOf(model)
% The blocks of a model with the values of their parameters, its lines and its solver.
b = sort(string(find_system(model, 'SearchDepth', 1, 'Type', 'block')));
c = strings(0, 1);
for k = 1:numel(b)
    d = fieldnames(get_param(b(k), 'DialogParameters'));
    v = cellfun(@(f) char(strtrim(formattedDisplayText(get_param(b(k), f)))), d, 'UniformOutput', false);
    c(end + 1, 1) = extractAfter(b(k), '/') + ": " + strjoin(v, ','); %#ok<AGROW>
end
c(end + 1, 1) = sprintf('%d lines', numel(find_system(model, 'FindAll', 'on', 'Type', 'line')));
for p = ["Solver", "RelTol", "AbsTol", "Description"]
    c(end + 1, 1) = p + " " + get_param(model, p); %#ok<AGROW>
end
end

function deleteIf(file)
if isfile(file)
    delete(file);
end
end

function stopIf(p)
if ~p.HasExited
    p.Kill();
    p.WaitForExit(5000);
end
end
