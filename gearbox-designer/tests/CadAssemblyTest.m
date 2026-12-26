classdef CadAssemblyTest < matlab.unittest.TestCase
    %CADASSEMBLYTEST The products of the part plans: places, constraints, the exploded view,
    %   their scripts and the comparison of what CATIA has built (gbd.cad.assemblyPlan,
    %   explode, vbs.assemblyScript, compareProduct). No CATIA is needed; that CATIA builds
    %   the products is CatiaCadTest's.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    properties
        Folder                             % a temporary folder for reports and jobs
    end

    methods (TestMethodSetup)
        function makeFolder(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.Folder = f.Folder;
        end
    end

    methods (Test)

        % ---- the places
        function testOneInstancePerQuantity(tc, arch)
            [P, A] = planOf(arch);
            for X = [A.normal, A.exploded]
                tc.verifyNumElements(X.instances, sum([P.parts.qty]));
                tc.verifyNumElements(unique({X.instances.name}), numel(X.instances));
                for p = P.parts
                    tc.verifyEqual(nnz(strcmp({X.instances.partId}, p.id)), p.qty, p.id);
                end
                % names CATIA can take apart: no '/', only ASCII
                tc.verifyEmpty(regexp(strjoin({X.instances.name}, ' '), '[^ -.0-~]', 'once'));
            end
        end

        function testPlacementMatchesThePlan(tc, arch)
            % a point of each part put into the assembly by the 12 numbers of CATIA, whose
            % first three are the X axis, lies where the plan has it
            [P, A] = planOf(arch);
            point = [31; -7; 12];
            at = 0;
            for p = P.parts
                for q = p.instances
                    at = at + 1;
                    M = A.normal.instances(at).M;
                    tc.verifyEqual(point(1) * M(1:3) + point(2) * M(4:6) + point(3) * M(7:9) + M(10:12), ...
                        (q.R * point).' + q.t, 'AbsTol', 1e-12, q.name);
                    R = reshape(M(1:9), 3, 3);
                    tc.verifyEqual(R.' * R, eye(3), 'AbsTol', 1e-12, q.name);
                    tc.verifyEqual(det(R), 1, 'AbsTol', 1e-12, q.name);
                end
            end
        end

        function testExplodedMovesEachPartAlongItsAxis(tc, arch)
            % planets, pins and rollers go outwards too, along the line from the sun; nothing
            % turns, and one part stays where it is
            [~, A] = planOf(arch);
            [n, e] = deal(A.normal.instances, A.exploded.instances);
            way = vertcat(e.M) - vertcat(n.M);
            tc.verifyEqual(way(:, 1:9), zeros(numel(n), 9));
            around = startsWith({n.partId}, 'planet');
            tc.verifyEqual(way(~around, 10:11), zeros(nnz(~around), 2));
            for k = find(around)
                out = n(k).M(10:11) / norm(n(k).M(10:11));
                tc.verifyGreaterThan(way(k, 10:11) * out.', 1);
                tc.verifyEqual(way(k, 10:11), (way(k, 10:11) * out.') * out, 'AbsTol', 1e-9);
            end
            tc.verifyTrue(any(way(:, 12) == 0));
        end

        function testExplodedPartsStandApart(tc, arch)
            % no two of them share any height where they overlap, seen from the front: the
            % exploded plan has no clash, not even with the housing opened, and the halves of
            % the housing are its two ends
            P = planOf(arch);
            z = zeros(0, 2);
            for k = 1:numel(P.parts)
                b = gbd.cad.partBox(P.parts(k));
                for j = 1:numel(P.parts(k).instances)
                    q = P.parts(k).instances(j);
                    P.parts(k).instances(j).t = q.t + q.explode;
                    z(end + 1, :) = q.t(3) + q.explode(3) + b([3 6]); %#ok<AGROW>
                end
            end
            tc.verifyEmpty(cadClashes(P));
            half = @(id) P.parts(strcmp({P.parts.id}, id)).instances.t(3) ...
                + gbd.cad.partBox(P.parts(strcmp({P.parts.id}, id)));
            [rear, front] = deal(half('housing_rear'), half('housing_front'));
            tc.verifyEqual(min(z(:, 1)), rear(3), 'AbsTol', 1e-9);
            tc.verifyEqual(nnz(z(:, 1) < rear(6) + 1), 1);
            tc.verifyEqual(nnz(z(:, 2) > front(3) - 1), 1);
        end

        function testExplodeTakesAnotherGap(tc)
            P = planOf('M1');
            ends = @(P) arrayfun(@(id) P.parts(strcmp({P.parts.id}, id)).instances.explode(3), ...
                ["housing_rear", "housing_front"]);
            wide = ends(gbd.cad.explode(P, 80));
            wider = ends(gbd.cad.explode(P, 100));
            tc.verifyLessThan(wider(1), wide(1));
            tc.verifyGreaterThan(wider(2), wide(2));
            % whole gaps apart, as the parts keep their lengths
            tc.verifyEqual(mod((wider - wide) / 20 + 0.5, 1), [0.5 0.5], 'AbsTol', 1e-9);
        end

        % ---- the constraints
        function testOnlyTheRearHousingIsFixed(tc, arch)
            [P, A] = planOf(arch);
            C = A.normal.constraints;
            fix = C(strcmp({C.type}, 'fix'));
            tc.verifyNumElements(fix, 1);
            tc.verifyEqual(fix.a, [P.parts(strcmp({P.parts.id}, 'housing_rear')).file '.1']);
            tc.verifyNumElements(unique({C.name}), numel(C));
            % the exploded one is a picture, every instance fixed
            C = A.exploded.constraints;
            tc.verifyEqual(unique({C.type}), {'fix'});
            tc.verifyEqual({C.a}, {A.exploded.instances.name});
        end

        function testEveryInstanceGetsAnAxisCoincidence(tc, arch)
            [P, A] = planOf(arch);
            C = A.normal.constraints;
            C = C(strcmp({C.type}, 'coincidence'));
            others = A.normal.instances(~strcmp({A.normal.instances.partId}, 'housing_rear'));
            tc.verifyEqual({C.instance}, {others.name});
            tc.verifyEqual({C.a}, strcat({others.name}, '/AXIS_Z'));
            for c = C
                tc.verifyTrue(isfield(linesOf(P, A, c.b), 'xy'), c.b);
            end
        end

        function testConstraintsAloneGiveThePlannedPlaces(tc, arch)
            % the assembly put together again from nothing but the rear housing half and the
            % constraints: every instance comes to stand where the plan has it, and each hangs
            % on one that hangs on the housing
            [P, A] = planOf(arch);
            C = A.normal.constraints;
            at = containers.Map();
            at(C(strcmp({C.type}, 'fix')).a) = [0 0 0];
            for turn = 1:10
                for q = A.normal.instances
                    c = C(strcmp({C.instance}, q.name));
                    if isKey(at, q.name) || ~isKey(at, instanceOf(c(1).b))
                        continue
                    end
                    axis = linesOf(P, A, c(strcmp({c.type}, 'coincidence')).b);
                    seat = at(instanceOf(c(1).b));
                    d = c(strcmp({c.type}, 'offset'));
                    z = seat(3) + heightOf(P, A, d.b) - d.value - heightOf(P, A, d.a);
                    at(q.name) = [seat(1:2) + axis.xy, z];
                end
            end
            for q = A.normal.instances
                tc.assertTrue(isKey(at, q.name), q.name);
                tc.verifyEqual(at(q.name), q.M(10:12), 'AbsTol', 1e-9, q.name);
            end
        end

        function testPlanetsHangOnTheirPins(tc)
            [P, A] = planOf('M1');
            C = A.normal.constraints;
            file = @(id) P.parts(strcmp({P.parts.id}, id)).file;
            for k = 1:P.parts(strcmp({P.parts.id}, 'planet')).qty
                on = @(id) C(strcmp({C.name}, sprintf('%s.%d-eksen', file(id), k))).b;
                tc.verifyEqual(on('planet'), sprintf('%s.%d/AXIS_Z', file('planet_pin'), k));
                tc.verifyEqual(on('planet_rollers'), sprintf('%s.%d/AXIS_Z', file('planet_pin'), k));
                tc.verifyEqual(on('planet_pin'), sprintf('%s.1/AXIS_P%d', file('carrier'), k));
            end
        end

        function testPartsOfAnIdlerHangOnTheirOwnShaft(tc)
            % both idlers of M3 are the same part twice: gears and bearings go to the nearer one
            [P, A] = planOf('M3');
            shaft = P.parts(strcmp({P.parts.id}, 'idler_pinion'));
            place = containers.Map({A.normal.instances.name}, {A.normal.instances.M});
            n = 0;
            for c = A.normal.constraints
                if strcmp(c.type, 'coincidence') && startsWith(c.b, [shaft.file '.'])
                    [own, seat] = deal(place(c.instance), place(instanceOf(c.b)));
                    tc.verifyEqual(own(10:11), seat(10:11), 'AbsTol', 1e-9, c.name);
                    n = n + 1;
                end
            end
            tc.verifyGreaterThan(n, 5);
        end

        function testOilSystemIsAProductOfItsOwn(tc)
            % the assembly takes the oil system as one instance; the pump and the tank stand
            % beside the gearbox; the exploded and the moving assembly are those without oil
            P = gbd.cad.partPlan(designCase('M4'), struct('lube', true));
            A = gbd.cad.assemblyPlan(P);
            tc.verifyEqual(fieldnames(A).', {'beside', 'oil', 'normal', 'exploded', 'motion'});
            tc.verifyEqual(unique({A.beside.partId}), sort(reshape(cellstr(P.oil.beside), 1, [])));
            oil = P.parts([P.parts.group] == 5);
            for p = oil
                tc.verifyEqual(nnz(strcmp({A.oil.instances.partId}, p.id)), p.qty * ~any(strcmp(p.id, P.oil.beside)), p.id);
            end
            tc.verifyTrue(all(ismember({'oil_pump', 'oil_tank'}, P.oil.beside)));
            tc.verifyEqual({A.oil.constraints.type}, repmat({'fix'}, 1, numel(A.oil.instances)));
            tc.verifyEqual(nnz(strcmp({A.normal.instances.file}, A.oil.file)), 1);
            rest = sum([P.parts([P.parts.group] ~= 5).qty]);
            tc.verifyEqual([numel(A.normal.instances), numel(A.exploded.instances)], [rest + 1, rest]);
            % the job builds the oil system before the assembly that takes it, and the script
            % looks for a CATProduct where there is no CATPart
            J = gbd.cad.writeJob(P, tc.Folder, tc.staging());
            made = J.scripts(strcmp({J.scripts.kind}, 'assembly'));
            tc.verifyEqual({made.partId}, {'assembly_oil', 'assembly', 'assembly_exploded', 'assembly_motion', 'assembly_fasteners'});
            txt = fileread(fullfile(J.user, 'Betikler', made(2).file));
            tc.verifySubstring(txt, sprintf('\r\nAddListed\r\n'));
            row = cadTable(fileread(fullfile(J.user, 'Betikler', [A.normal.file '.csv']), 'Encoding', 'UTF-8'), [A.oil.file '.1']);
            tc.verifyEqual(row(:, 2), {A.oil.file});
            tc.verifySubstring(fileread(fullfile(J.user, 'Betikler', 'catlib.vbs')), 'Function ModelOf(file)');
            % the parts of both trees together are the parts list
            T = gbd.cad.compareTree(P, {cadProductReport(A.normal, tc.Folder), cadProductReport(A.oil, tc.Folder)});
            tc.verifyEqual(T.state, 'pass');
            tc.verifyEqual([T.planned, T.created], [1 1] * (numel(P.parts) - numel(P.oil.beside)));
        end

        function testPlanWithoutASeatGivesNoAssembly(tc)
            P = gbd.cad.partPlan(designCase('M1'), struct('include', {{'sun', 'planet'}}));
            tc.verifyEmpty(gbd.cad.assemblyPlan(P));
            tc.verifyEmpty(gbd.cad.assemblyPlan(cadKindsPlan()));
            J = gbd.cad.writeJob(P, tc.Folder, tc.staging());
            tc.verifyEqual({J.scripts.kind}, {'part', 'part'});
            % without the propeller shaft nothing says how fast the others turn: no moving assembly
            P = gbd.cad.partPlan(designCase('M1'), struct('include', {{'housing_rear', 'housing_mid', 'pinion'}}));
            tc.verifyEqual(fieldnames(gbd.cad.assemblyPlan(P)).', {'normal', 'exploded'});
            J = gbd.cad.writeJob(P, tc.Folder, tc.staging());
            tc.verifyEqual({J.scripts.partId}, {'pinion', 'housing_rear', 'housing_mid', 'assembly', 'assembly_exploded'});
        end

        function testInstanceBesideEveryAxisRefused(tc)
            P = planOf('M1');
            k = strcmp({P.parts.id}, 'gear');
            P.parts(k).instances.t(1) = 0.01;
            tc.verifyError(@() gbd.cad.assemblyPlan(P), 'gbd:cad:assembly');
        end

        function testPlanFromTheJobFile(tc, arch)
            % the job read back from job.json gives the same products
            [P, A] = planOf(arch);
            B = gbd.cad.assemblyPlan(jsondecode(jsonencode(P)));
            for w = {'normal', 'exploded'}
                [a, b] = deal(A.(w{1}), B.(w{1}));
                tc.verifyEqual({b.instances.name}, {a.instances.name});
                tc.verifyEqual(vertcat(b.instances.M), vertcat(a.instances.M), 'AbsTol', 1e-12);
                tc.verifyEqual(rmfield(b.constraints, 'value'), rmfield(a.constraints, 'value'));
                tc.verifyEqual([b.constraints.value], [a.constraints.value], 'AbsTol', 1e-9);
            end
        end

        % ---- the scripts
        function testScriptCreatesEveryPlannedInstanceAndConstraint(tc, arch)
            [~, A] = planOf(arch);
            for X = [A.normal, A.exploded]
                [txt, data] = gbd.cad.vbs.assemblyScript(X);
                tc.verifySubstring(txt, sprintf('\r\nAddListed\r\nCheck\r\n'));
                tc.verifySubstring(txt, sprintf('\r\nPaintListed\r\nCheck\r\n'));
                [add, head] = cadTable(data);
                tc.verifyEqual(add(:, 1:2), [{X.instances.name}; {X.instances.file}].');
                tc.verifyEqual(str2double(add(:, 3:18)), [vertcat(X.instances.M), vertcat(X.instances.color), ...
                    vertcat(X.instances.opacity)], 'AbsTol', 1e-7);
                tc.verifyEqual(head(12:18), {'x [mm]', 'y [mm]', 'z [mm]', 'red', 'green', 'blue', 'opacity'});
                fix = regexp(txt, '^FixInstance "([^"]+)", "([^"]+)"\r', 'tokens', 'lineanchors');
                on = regexp(txt, '^AxisOnAxis "([^"]+)", "([^"]+)", "([^"]+)", "([^"]+)"\r', 'tokens', 'lineanchors');
                off = regexp(txt, '^PlaneFromPlane "([^"]+)", "([^"]+)", "([^"]+)", "([^"]+)", (\S+)\r', ...
                    'tokens', 'lineanchors');
                C = X.constraints;
                of = @(type) C(strcmp({C.type}, type));
                tc.verifyEqual(vertcat(fix{:}), [{of('fix').name}; {of('fix').a}].');
                tc.verifyNumElements([fix, on, off], numel(C));
                if ~isempty(on)
                    c = of('coincidence');
                    tc.verifyEqual(vertcat(on{:}), [{c.name}; {c.instance}; {c.a}; {c.b}].');
                    c = of('offset');
                    off = vertcat(off{:});
                    tc.verifyEqual(off(:, 1:4), [{c.name}; {c.instance}; {c.a}; {c.b}].');
                    tc.verifyEqual(str2double(off(:, 5)).', [c.value], 'AbsTol', 1e-7);
                end
            end
        end

        function testScriptKeepsTheRules(tc)
            % a dot in the numbers, every step noted before and checked after it, no path
            [~, A] = planOf('M2');
            txt = gbd.cad.vbs.assemblyScript(A.normal);
            tc.verifyEmpty(regexp(txt, '\d,\d', 'once'));
            tc.verifyEmpty(regexp(txt, '[A-Za-z]:\\', 'once'));
            tc.verifyFalse(contains(txt, {'CreateObject("CATIA', '.Close'}));
            line = strsplit(txt, sprintf('\r\n'));
            after = line(find(strcmp(line, 'On Error Resume Next'), 1) + 1:end);
            calls = after(~cellfun(@isempty, regexp(after, '^[A-Z]\w+', 'once')) ...
                & ~startsWith(after, 'BeginStep ') & ~strcmp(after, 'Check') & ~strcmp(after, 'EndReport'));
            tc.verifyNumElements(calls, nnz(strcmp(line, 'Check')));
            tc.verifyEqual(nnz(startsWith(line, 'BeginStep ')), ...
                numel(A.normal.constraints) + 7);
            tc.verifyLessThan(find(startsWith(line, 'NeedParts '), 1), find(strcmp(line, 'Connect'), 1));
        end

        function testJobHasTheProductsAfterTheParts(tc)
            [P, A] = planOf('M1');
            J = gbd.cad.writeJob(P, tc.Folder, tc.staging());
            tc.verifyEqual({J.scripts.kind}, [repmat({'part'}, 1, numel(P.parts)), repmat({'assembly'}, 1, 4)]);
            tc.verifyEqual({J.scripts(end - 3:end).result}, {'CAD\RGB-montaj.CATProduct', ...
                'CAD\RGB-montaj-patlatilmis.CATProduct', 'CAD\RGB-hareket.CATProduct', 'CAD\RGB-montaj-civatali.CATProduct'});
            tc.verifyEqual({A.normal.file, A.exploded.file, A.motion.file}, ...
                {'RGB-montaj', 'RGB-montaj-patlatilmis', 'RGB-hareket'});
            for s = J.scripts(end - 3:end)
                tc.verifyTrue(isfile(fullfile(J.stage, 'Betikler', s.file)), s.file);
            end
            opts = tc.staging();
            opts.products = {};
            J = gbd.cad.writeJob(P, tc.Folder, opts);
            tc.verifyEqual(unique({J.scripts.kind}), {'part'});
        end

        function testProductWithoutItsPartsStopsBeforeCatia(tc)
            % the script ends and names the missing parts; it has not asked for CATIA
            [P, A] = planOf('M0');
            J = gbd.cad.writeJob(P, tc.Folder, tc.staging());
            for p = P.parts(2:end)
                gbd.io.writeAtomic(fullfile(J.stage, 'CAD', [p.file '.CATPart']), 'part');
            end
            r = gbd.cad.runScript(fullfile(J.stage, 'Betikler', [A.normal.file '.wsf']), 30);
            tc.verifyEqual({r.status, r.exitCode}, {'script_error', 3}, r.stderr);
            tc.verifySubstring(r.stdout, ['not built yet: ' P.parts(1).file]);
            C = gbd.cad.compareProduct(A, J.stage, 'normal');
            tc.verifyEqual(C.state, 'finding');
            tc.verifyEqual({C.rows.id}, {'report', 'error_1'});
        end

        % ---- the comparison
        function testProductCompares(tc, arch)
            [P, A] = planOf(arch);
            for w = {'normal', 'exploded'}
                file = cadProductReport(A.(w{1}), tc.Folder);
                C = gbd.cad.compareProduct(A, tc.Folder, w{1});
                tc.verifyEqual(C.state, 'pass');
                tc.verifyEqual({C.rows.state}, repmat({'pass'}, 1, numel(C.rows)));
                n = numel(A.(w{1}).constraints);
                tc.verifyEqual([C.planned, C.created], [n n]);
                tc.verifySubstring(C.text_tr, sprintf('planlanan = oluşan: %d/%d', n, n));
                T = gbd.cad.compareTree(P, file);
                tc.verifyEqual({T.state, T.created}, {'pass', numel(P.parts)});
            end
        end

        function testMissingInstanceIsAFinding(tc)
            [P, A] = planOf('M1');
            planet = P.parts(strcmp({P.parts.id}, 'planet'));
            gone = sprintf('%s.%d', planet.file, numel(planet.instances));
            file = cadProductReport(A.normal, tc.Folder, {['^RGB-montaj;instance;' gone ';.*$'], ''});
            C = gbd.cad.compareProduct(A, tc.Folder, 'normal');
            tc.verifyEqual(C.state, 'finding');
            tc.verifyEqual(C.missing, {gone});
            r = C.rows(strcmp({C.rows.id}, 'instances'));
            tc.verifyEqual({r.state, r.value, r.limit}, {'finding', r.limit - 1, sum([P.parts.qty])});
            tc.verifySubstring(r.reason_tr, gone);
            T = gbd.cad.compareTree(P, file);
            tc.verifyEqual(T.state, 'finding');
        end

        function testOtherPartAndExtraInstanceAreFindings(tc)
            [P, A] = planOf('M1');
            sun = P.parts(strcmp({P.parts.id}, 'sun')).file;
            row = sprintf(['RGB-montaj;instance;%s.1;RGB-99-001;0 1 0 -1 0 0 0 0 1 0 0 0\r\n' ...
                'RGB-montaj;instance;Part1.1;Part1;1 0 0 0 1 0 0 0 1 0 0 0'], sun);
            cadProductReport(A.normal, tc.Folder, {['^RGB-montaj;instance;' sun '\.1;.*$'], row});
            C = gbd.cad.compareProduct(A, tc.Folder, 'normal');
            tc.verifyEqual(C.extra, {'Part1.1'});
            r = C.rows(strcmp({C.rows.id}, 'instances'));
            tc.verifySubstring(r.reason_en, 'RGB-99-001');
            tc.verifySubstring(r.reason_en, 'Part1.1');
        end

        function testMovedAndTurnedInstancesAreFindings(tc)
            % by more than the rounding of numbers: 0.01 mm, 0.001 degrees
            [P, A] = planOf('M1');
            ring = P.parts(strcmp({P.parts.id}, 'ring')).file;
            for c = {'place', 'turn'}
                B = A;
                k = strcmp({A.normal.instances.name}, [ring '.1']);
                M = A.normal.instances(k).M;
                if strcmp(c{1}, 'place')
                    M(12) = M(12) + 0.01;
                else
                    M(1:9) = reshape(reshape(M(1:9), 3, 3) * [cosd(1e-3) -sind(1e-3) 0; sind(1e-3) cosd(1e-3) 0; 0 0 1], 1, 9);
                end
                B.normal.instances(k).M = M;
                cadProductReport(B.normal, tc.Folder);
                C = gbd.cad.compareProduct(A, tc.Folder, 'normal');
                odd = C.rows(~strcmp({C.rows.state}, 'pass'));
                tc.verifyEqual({odd.id}, c);
                tc.verifyEqual(odd.state, 'finding');
                tc.verifySubstring(odd.reason_tr, [ring '.1']);
                if strcmp(c{1}, 'turn')
                    tc.verifySubstring(odd.reason_tr, [' 0,001' char(176) ' farklı']);
                    tc.verifySubstring(odd.reason_en, [' by 0.001' char(176) '.']);
                end
            end
        end

        function testConstraintFallbackIsAFixAndAFinding(tc)
            [P, A] = planOf('M1');
            name = [P.parts(strcmp({P.parts.id}, 'gear')).file '.1-eksen'];
            cadProductReport(A.normal, tc.Folder, {['(;constraint;' name ';coincidence;)ok'], '$1fallback_fix'});
            C = gbd.cad.compareProduct(A, tc.Folder, 'normal');
            tc.verifyEqual(C.state, 'finding');
            tc.verifyEqual(C.created, C.planned - 1);
            r = C.rows(strcmp({C.rows.id}, 'constraint_1'));
            tc.verifySubstring(r.label_tr, name);
            tc.verifySubstring(r.reason_tr, 'sabitlendi');
            c = A.normal.constraints(strcmp({A.normal.constraints.name}, name));
            tc.verifySubstring(r.reason_en, c.a);
            tc.verifySubstring(r.reason_en, c.b);
        end

        function testFailedAndAbsentConstraintsAreFindings(tc)
            [P, A] = planOf('M1');
            name = [P.parts(strcmp({P.parts.id}, 'gear')).file '.1-konum'];
            for c = {'$1failed', 'sağlanmıyor'; '', 'CATIA''da yok'}.'
                cadProductReport(A.normal, tc.Folder, {['^(.*;constraint;' name ';offset;)ok\r?$'], c{1}});
                C = gbd.cad.compareProduct(A, tc.Folder, 'normal');
                tc.verifyEqual({C.state, C.created}, {'finding', C.planned - 1});
                r = C.rows(strcmp({C.rows.id}, 'constraint_1'));
                tc.verifySubstring(r.reason_tr, c{2});
            end
        end

        function testClashesOfCatiaAreFindings(tc)
            [P, A] = planOf('M1');
            [a, b] = deal([P.parts(1).file '.1'], [P.parts(2).file '.1']);
            cadProductReport(A.normal, tc.Folder, {'^RGB-montaj;clashes;;;0', ...
                sprintf('RGB-montaj;clash;%s;%s;0.25\r\nRGB-montaj;clash;%s;x;0.1\r\nRGB-montaj;clashes;;;2', a, b, a)});
            C = gbd.cad.compareProduct(A, tc.Folder, 'normal');
            r = C.rows(strcmp({C.rows.id}, 'clashes'));
            tc.verifyEqual({C.state, r.state, r.value, r.limit}, {'finding', 'finding', 2, 0});
            tc.verifySubstring(r.reason_tr, '0,25');
            tc.verifySubstring(r.reason_en, b);
            % CATIA without the licence of the check: nothing is said to have passed
            cadProductReport(A.normal, tc.Folder, {'^RGB-montaj;clashes;;;0', 'RGB-montaj;clashes;;;none'});
            C = gbd.cad.compareProduct(A, tc.Folder, 'normal');
            r = C.rows(strcmp({C.rows.id}, 'clashes'));
            tc.verifyEqual({C.state, r.state}, {'not_evaluated', 'not_evaluated'});
            tc.verifySubstring(r.reason_en, 'licence');
        end

        function testNoReportIsNotEvaluatedNeverPassed(tc)
            [~, A] = planOf('M0');
            C = gbd.cad.compareProduct(A, tc.Folder, 'normal');
            tc.verifyEqual({C.state, C.created}, {'not_evaluated', 0});
            file = cadProductReport(A.normal, tc.Folder, {'^RGB-montaj;end;.*$', ''});
            tc.assertTrue(isfile(file));
            C = gbd.cad.compareProduct(A, tc.Folder, 'normal');
            tc.verifyEqual({C.state, C.created}, {'not_evaluated', 0});
            tc.verifyEqual({C.rows.id}, {'report'});
        end

        function testRunOfAJobReportsItsProducts(tc)
            % a job whose files are all there: the products have their rows in the report of the
            % run, under their own names
            [P, A] = planOf('M0');
            J = gbd.cad.writeJob(P, tc.Folder, tc.staging());
            for s = J.scripts
                gbd.io.writeAtomic(fullfile(J.stage, s.result), 'file');
            end
            for X = {A.normal, A.exploded, A.motion}
                copyfile(cadProductReport(X{1}, tc.Folder), fullfile(J.stage, 'GeriOkuma'));
            end
            c = struct('state', 'connected');
            R = gbd.cad.runJob(J, struct('probe', c));
            tc.verifyEqual(R.stopped, '');
            tc.verifyEqual({R.products.state}, {'pass', 'pass', 'pass'});
            tc.verifyEqual({R.tree.state, numel(R.compare.parts)}, {'pass', numel(P.parts)});
            rows = R.report.rows(end - 3:end - 1);
            tc.verifyEqual({rows.id}, {'assembly', 'assembly_exploded', 'assembly_motion'});
            tc.verifyEqual({rows.state}, repmat({'skipped'}, 1, 3));
            tc.verifyEqual({rows.name_tr}, {'Montaj', 'Patlatılmış görünüş', 'Hareketli montaj'});
            tc.verifyEqual([rows.created], [numel(A.normal.constraints), numel(A.exploded.constraints), ...
                numel(A.motion.ties) + numel(A.motion.joints)]);
        end

        function testRunOfAJobWithItsOilSystem(tc)
            % the pump and the tank stand beside the gearbox and are in no product: the run goes
            % on to the oil system and the three assemblies
            P = gbd.cad.partPlan(designCase('M4'), struct('lube', true));
            J = gbd.cad.writeJob(P, tc.Folder, tc.staging());
            for s = J.scripts
                gbd.io.writeAtomic(fullfile(J.stage, s.result), 'file');
            end
            R = gbd.cad.runJob(J, struct('probe', struct('state', 'connected')));
            tc.verifyEqual(R.stopped, '');
            tc.verifyEqual({R.products.id}, {'assembly_oil', 'assembly', 'assembly_exploded', 'assembly_motion'});
        end

        function testTextsFollowTheRules(tc)
            T = {gbd.ui.str('tr'), gbd.ui.str('en')};
            keys = fieldnames(T{1});
            keys = keys(startsWith(keys, 'cadassembly_'));
            tc.verifyGreaterThan(numel(keys), 10);
            for k = keys'
                for j = 1:2
                    s = T{j}.(k{1});
                    tc.verifyFalse(contains(s, ';'), k{1});
                    tc.verifyFalse(contains(s, '_'), k{1});
                    words = cellfun(@(x) numel(strsplit(strtrim(x))), regexp(s, '[.:] ', 'split'));
                    tc.verifyLessThanOrEqual(max(words), 20, k{1});
                end
            end
        end
    end

    methods (Access = private)
        function opts = staging(tc)
            opts = struct('staging', fullfile(tc.Folder, 'stage'));
        end
    end
end

function [P, A] = planOf(arch)
% The part plan of the design case and its products, kept for the session.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, arch)
    P = gbd.cad.partPlan(designCase(arch));
    kept(arch) = {P, gbd.cad.assemblyPlan(P)};
end
c = kept(arch);
[P, A] = c{:};
end

function name = instanceOf(ref)
name = extractBefore(ref, '/');
end

function [p, name] = partOf(P, A, ref)
% The part of the instance of a reference '<instance>/<name>', and that name.
q = A.normal.instances(strcmp({A.normal.instances.name}, instanceOf(ref)));
p = P.parts(strcmp({P.parts.id}, q.partId));
name = extractAfter(ref, '/');
end

function s = linesOf(P, A, ref)
% xy of a named line in the frame of its part, turned as its instance is.
[p, name] = partOf(P, A, ref);
r = p.refs(strcmp({p.refs.name}, name) & strcmp({p.refs.type}, 'line'));
q = A.normal.instances(strcmp({A.normal.instances.name}, instanceOf(ref)));
s.xy = reshape(r.center, 1, 2) * [q.M(1:2); q.M(4:5)];
end

function z = heightOf(P, A, ref)
[p, name] = partOf(P, A, ref);
z = p.refs(strcmp({p.refs.name}, name) & strcmp({p.refs.type}, 'plane')).z;
end
