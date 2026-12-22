classdef CadMotionTest < matlab.unittest.TestCase
    %CADMOTIONTEST The moving assembly of the part plans: its joints, the speeds from the tooth
    %   counts, the places of the turning parts, the script and the comparison of what the
    %   mechanism of CATIA does (gbd.cad.motionPlan, motionPlaces, vbs.assemblyScript,
    %   compareProduct). The speeds are held against the ratio of the design, against those of
    %   the 3-D view, which come from closed formulas, and against the teeth themselves. No
    %   CATIA is needed; that its mechanism turns so is CatiaCadTest's.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    properties
        Folder
    end

    methods (TestMethodSetup)
        function makeFolder(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.Folder = f.Folder;
        end
    end

    methods (Test)

        % ---- the speeds
        function testInputTurnsAtTheRatioOfTheDesign(tc, arch)
            [P, X, L] = planOf(arch);
            C = gbd.arch.catalog();
            way = 1 - 2 * strcmp(C(strcmp({C.code}, arch)).rotation, 'opposite');
            input = speedsOf(P, X, inputOf(P));
            tc.verifyEqual(input, way * L.key.ratio, 'RelTol', 1e-9);
            tc.verifyEqual(speedsOf(P, X, 'prop_shaft'), 1, 'AbsTol', 1e-12);
        end

        function testSpeedsAreThoseOfTheView(tc, arch)
            % every gear and carrier turns as in the 3-D view of the app
            [P, X, L] = planOf(arch);
            f = figure('Visible', 'off');
            tc.addTeardown(@close, f);
            C = gbd.arch.catalog();
            p = C(strcmp({C.code}, arch)).draw(axes(f), L);
            out = p.motion(strcmp({p.motion.role}, 'output')).speed;
            for id = unique({p.motion.part})
                own = unique(regexprep({P.parts.id}, '\d$', ''));
                tc.assertTrue(any(strcmp(own, id{1})), id{1});
                want = sort([p.motion(strcmp({p.motion.part}, id{1})).speed] / out);
                tc.verifyEqual(sort(speedsOf(P, X, id{1})), want, 'RelTol', 1e-9, id{1});
            end
        end

        function testTeethStayInMesh(tc, arch)
            % the whole gearbox turned to where it stands at the times CATIA is asked for, and
            % cut at every height: no tooth runs into another. One gear at a hundredth more
            % speed does.
            [P, X] = planOf(arch);
            for t = X.check_s(2:end)
                tc.verifyEmpty(cadClashes(movedTo(P, X, t)), sprintf('%g s', t));
            end
            k = find(strcmp({X.joints.instance}, instanceOf(P, inputOf(P))));
            X.joints(k).turns = X.joints(k).turns .* [101 100];
            tc.verifyNotEmpty(cadClashes(movedTo(P, X, X.check_s(end))));
        end

        % ---- the joints
        function testEveryInstanceIsHeldOnce(tc, arch)
            [P, X] = planOf(arch);
            held = [{X.ground}, {X.ties.instance}, {X.joints.instance}];
            tc.verifyEqual(sort(held), sort({X.instances.name}));
            tc.verifyTrue(all(ismember({X.ties.onto}, [{X.ground}, {X.joints.instance}])));
            on = @(id) X.ties(strcmp({X.ties.instance}, instanceOf(P, id))).onto;
            % what does not turn is one with the rear housing half
            still = {'housing_front', 'brg_prop_roller', 'brg_prop_qj'};
            rings = {P.parts(strcmp({P.parts.kind}, 'ring')).id};
            for id = [still, rings]
                tc.verifyEqual(on(id{1}), X.ground, id{1});
            end
            % the pins and rollers go with the carrier, the carrier with its shaft
            if any(strcmp({P.parts.id}, 'planet_rollers'))
                tc.verifyEqual(on('planet_rollers'), on('carrier'));
                tc.verifyEqual(on('planet_pin'), instanceOf(P, 'prop_shaft'));
            end
        end

        function testJointsStandOnTheirAxes(tc, arch)
            % the axis and the plane a joint takes on the other part, put into the assembly,
            % give the place of the part that turns
            [P, X] = planOf(arch);
            for j = X.joints
                q = X.instances(strcmp({X.instances.name}, j.instance));
                s = X.instances(strcmp({X.instances.name}, j.onto));
                [p, o] = deal(P.parts(strcmp({P.parts.id}, q.partId)), P.parts(strcmp({P.parts.id}, s.partId)));
                tc.verifyEqual(extractBefore(j.axis, '/'), j.onto);
                r = o.refs(strcmp({o.refs.name}, extractAfter(j.axis, '/')));
                tc.verifyEqual(s.M(10:11) + r.center * [s.M(1:2); s.M(4:5)], q.M(10:11), 'AbsTol', 1e-9, j.name);
                z = @(p) p.refs(strcmp({p.refs.name}, 'REF_A')).z;
                tc.verifyEqual(s.M(12) + z(o) + j.offset, q.M(12) + z(p), 'AbsTol', 1e-9, j.name);
                if startsWith(p.id, 'planet')
                    tc.verifyEqual(o.kind, 'carrier');
                else
                    tc.verifyEqual(o.id, 'housing_rear');
                end
            end
        end

        function testFractionsAreWholeNumbers(tc, arch)
            % the formula in CATIA shows the tooth counts, not a rounded number
            [~, X] = planOf(arch);
            for j = X.joints
                tc.verifyEqual(j.turns, round(j.turns), j.name);
                tc.verifyGreaterThan(j.turns(2), 0);
                tc.verifyLessThan(max(abs(j.turns)), 1e7);
            end
        end

        % ---- the places
        function testPlacesInTime(tc, arch)
            % at 0 s those of the assembly; after one turn of the propeller its shaft and what it
            % carries are back, and every gear on it has kept its distance from the axis
            [P, X] = planOf(arch);
            M0 = vertcat(X.instances.M);
            tc.verifyEqual(gbd.cad.motionPlaces(X, 0), M0, 'AbsTol', 1e-12);
            M = gbd.cad.motionPlaces(X, X.turn_s);
            head = instanceOf(P, 'prop_shaft');
            with = strcmp({X.instances.name}, head) | ismember({X.instances.name}, ...
                {X.ties(ismember({X.ties.onto}, {head, X.ground})).instance});
            tc.verifyEqual(M(with, :), M0(with, :), 'AbsTol', 1e-9);
            M = gbd.cad.motionPlaces(X, 0.31 * X.turn_s);
            tc.verifyEqual(vecnorm(M(:, 10:11), 2, 2), vecnorm(M0(:, 10:11), 2, 2), 'AbsTol', 1e-9);
            tc.verifyEqual(M(:, 12), M0(:, 12));
            % the propeller by 0.31 turns, anticlockwise seen from +Z
            k = strcmp({X.instances.name}, head);
            turn = atan2d(M(k, 2), M(k, 1)) - atan2d(M0(k, 2), M0(k, 1));
            tc.verifyEqual(mod(turn, 360), 0.31 * 360, 'AbsTol', 1e-9);
        end

        function testTheTimesOfTheCheckAreReached(tc, arch)
            % CATIA holds the time of a mechanism at 10 s: a later one would be read as 10 s.
            % At the last one every gear has left its place by some teeth.
            [P, X] = planOf(arch);
            tc.verifyEqual(X.check_s(1), 0);
            tc.verifyLessThanOrEqual(max(X.check_s), 10);
            for p = P.parts
                if ~isempty(p.gear) && ~strcmp(p.kind, 'ring')
                    share = max(X.check_s) / X.turn_s;
                    tc.verifyGreaterThan(share * p.gear.z * abs(speedsOf(P, X, p.id)), 2, p.id);
                end
            end
        end

        function testPlanetsGoRoundWithTheirPins(tc)
            [P, X] = planOf('M1');
            M = gbd.cad.motionPlaces(X, 13.8);
            of = @(id) M(strcmp({X.instances.partId}, id), :);
            [planet, pin, rollers] = deal(of('planet'), of('planet_pin'), of('planet_rollers'));
            tc.verifyEqual(planet(:, 10:11), pin(:, 10:11), 'AbsTol', 1e-9);
            tc.verifyEqual(rollers(:, 10:11), pin(:, 10:11), 'AbsTol', 1e-9);
            tc.verifyGreaterThan(norm(planet(1, 10:11) - X.instances(strcmp({X.instances.name}, ...
                instanceOf(P, 'planet'))).M(10:11)), 1);
        end

        function testContradictingTeethRefused(tc)
            % a ring with a tooth more: no speed of the planets fits both
            P = planOf('M1');
            k = strcmp({P.parts.id}, 'gear');
            P.parts(end + 1) = P.parts(k);
            P.parts(end).gear.z = P.parts(end).gear.z + 1;
            P.parts(end).id = 'gear2';
            P.parts(end).file = 'X';
            P.layout.seats(end + 1) = struct('part', 'gear2', 'on', P.layout.seats(strcmp({P.layout.seats.part}, 'gear')).on);
            tc.verifyError(@() gbd.cad.assemblyPlan(P), 'gbd:cad:motion');
        end

        function testPlanFromTheJobFile(tc, arch)
            [P, X] = planOf(arch);
            Y = gbd.cad.assemblyPlan(jsondecode(jsonencode(P))).motion;
            tc.verifyEqual(Y.ties, X.ties);
            tc.verifyEqual({Y.joints.axis}, {X.joints.axis});
            tc.verifyEqual(vertcat(Y.joints.turns), vertcat(X.joints.turns));
            tc.verifyEqual(gbd.cad.motionPlaces(Y, 18), gbd.cad.motionPlaces(X, 18), 'AbsTol', 1e-9);
        end

        % ---- the script
        function testScriptMakesEveryJoint(tc, arch)
            [~, X] = planOf(arch);
            txt = gbd.cad.vbs.assemblyScript(X);
            tie = regexp(txt, '^TieInstance "([^"]+)", "([^"]+)", "([^"]+)"\r', 'tokens', 'lineanchors');
            tc.verifyEqual(vertcat(tie{:}), [{X.ties.name}; {X.ties.instance}; {X.ties.onto}].');
            turn = regexp(txt, ['^TurnInstance "([^"]+)", "([^"]+)", "([^"]+)", "([^"]+)", (\S+), ' ...
                '"6deg \* \((-?\d+)\.0\) / (\d+)\.0"\r'], 'tokens', 'lineanchors');
            turn = vertcat(turn{:});
            tc.verifyEqual(turn(:, 1:4), [{X.joints.name}; {X.joints.instance}; {X.joints.onto}; {X.joints.axis}].');
            tc.verifyEqual(str2double(turn(:, 5)).', [X.joints.offset], 'AbsTol', 1e-7);
            tc.verifyEqual(str2double(turn(:, 6:7)), vertcat(X.joints.turns));
            % no constraint of its own: a joint sets those it needs
            tc.verifyEmpty(regexp(txt, '^(FixInstance|AxisOnAxis|PlaneFromPlane) ', 'once', 'lineanchors'));
            tc.verifyNumElements(strfind(txt, 'NewMechanism '), 1);
            tc.verifyLessThan(strfind(txt, 'CheckMotion Array('), strfind(txt, 'SaveProduct'));
            tc.verifyTrue(all(txt < 128));
            line = strsplit(txt, sprintf('\r\n'));
            tc.verifyEqual(nnz(startsWith(line, 'TurnInstance ')), numel(X.joints));
        end

        function testNotesTellHowToPlayIt(tc)
            [P, X] = planOf('M0');
            J = gbd.cad.writeJob(P, tc.Folder, struct('staging', fullfile(tc.Folder, 'stage')));
            txt = fileread(fullfile(J.user, 'NASIL_CALISTIRILIR.txt'), 'Encoding', 'UTF-8');
            tc.verifyNumElements(strfind(txt, 'Simulation with Laws'), 2);
            tc.verifyNumElements(strfind(txt, [X.file '.CATProduct']), 2);
            tc.verifySubstring(txt, 'Pervane 60 saniyede bir tur atar.');
        end

        % ---- the film
        function testFilmScript(tc, arch)
            [P, X] = planOf(arch);
            txt = gbd.cad.vbs.filmScript(X, 125, 0.0123);
            tc.verifyTrue(all(txt < 128));
            tc.verifySubstring(txt, 'FilmMotion "RGB-hareket-video", 125, 0.0123');
            tc.verifySubstring(txt, ['StartReport "RGB-hareket-video", "Aktarim\RGB-hareket-video\0125.jpg"']);
            tc.verifyFalse(contains(txt, {'SaveProduct', 'SafeSaveAs', '.Close'}));
            % every part of the housing is out of the way, two halves or three parts
            hidden = regexp(txt, 'HideInstances Array\(([^)]*)\)', 'tokens', 'once');
            housing = P.parts(strcmp({P.parts.kind}, 'housing'));
            tc.verifyEqual(sort(strsplit(hidden{1}, ', ')), sort(strcat('"', {housing.file}, '.1"')));
            n = nnz(strcmp({P.parts.kind}, 'ring') | strcmp({P.parts.kind}, 'carrier'));
            tc.verifyNumElements(strfind(txt, 'PaintInstances '), n);
        end

        function testFilmNeedsTheMovingAssembly(tc)
            % nothing is run, and the reason says what to do
            P = planOf('M0');
            J = gbd.cad.writeJob(P, tc.Folder, struct('staging', fullfile(tc.Folder, 'stage')));
            V = gbd.cad.motionVideo(J);
            tc.verifyEmpty(V.file);
            tc.verifyEmpty(V.run);
            tc.verifySubstring(V.reason_tr, 'Önce işi');
            tc.verifySubstring(V.reason_en, 'first');
        end

        function testPicturesBecomeAFilm(tc)
            % 30 pictures of a square that goes to the right, with marks where CATIA has its
            % compass and its axes: the film has them all, cut to the way of the square and a rim
            % of 16 pixels. The square fills whole blocks of the JPEG, which leaves its edges sharp.
            pictures = fullfile(tc.Folder, 'pictures');
            mkdir(pictures);
            for k = 1:30
                I = 255 * ones(500, 900, 3, 'uint8');
                I(201:264, 97 + 8 * k:160 + 8 * k, :) = 0;
                I(20:60, 800:860, :) = 0;
                I(470:490, 850:880, :) = 0;
                imwrite(I, fullfile(pictures, sprintf('%04d.jpg', k)));
            end
            file = gbd.cad.filmOfPictures(pictures, fullfile(tc.Folder, 'a.mp4'), 25);
            v = VideoReader(file);
            tc.verifyEqual(v.FrameRate, 25, 'AbsTol', 0.1);
            tc.verifyEqual(v.Duration, 30 / 25, 'AbsTol', 0.06);
            tc.verifyEqual([v.Width, v.Height], [400 - 105 + 33, 64 + 32]);
            I = readFrame(v);
            tc.verifyLessThan(mean(I(40:50, 30:60, 1), 'all'), 40);
            tc.verifyGreaterThan(mean(I(:, end - 40:end, :), 'all'), 240);
            tc.verifyEmpty(dir(fullfile(tc.Folder, 'tp*.mp4')));
            tc.verifyError(@() gbd.cad.filmOfPictures(tc.Folder, fullfile(tc.Folder, 'b.mp4'), 25), 'gbd:cad:film');
        end

        function testTeethDoNotSeemToTurnBack(tc, arch)
            % between two pictures no gear goes on by more than 0.3 of its pitch, and one by that
            [P, X] = planOf(arch);
            M = {gbd.cad.motionPlaces(X, 0), gbd.cad.motionPlaces(X, X.frame_s)};
            share = 0;
            for p = P.parts
                if isempty(p.gear) || strcmp(p.kind, 'ring')
                    continue
                end
                for k = find(strcmp({X.instances.partId}, p.id))
                    turn = @(m) atan2d(m(2), m(1));
                    by = turn(M{2}(k, :)) - turn(M{1}(k, :));
                    if startsWith(p.id, 'planet')          % as the carrier sees it
                        by = by - (atan2d(M{2}(k, 11), M{2}(k, 10)) - atan2d(M{1}(k, 11), M{1}(k, 10)));
                    end
                    share(end + 1) = abs(mod(by + 180, 360) - 180) * p.gear.z / 360; %#ok<AGROW>
                end
            end
            tc.verifyEqual(max(share), 0.3, 'AbsTol', 1e-6);
        end

        % ---- the comparison
        function testMotionCompares(tc, arch)
            [P, X] = planOf(arch);
            A = gbd.cad.assemblyPlan(P);
            cadProductReport(X, tc.Folder);
            C = gbd.cad.compareProduct(A, tc.Folder, 'motion');
            tc.verifyEqual({C.rows.state}, repmat({'pass'}, 1, numel(C.rows)));
            tc.verifyTrue(all(ismember({'joints', 'motion', 'motion_turn', 'clashes'}, {C.rows.id})));
            tc.verifyFalse(any(strcmp({C.rows.id}, 'constraints')));
            tc.verifyEqual([C.planned, C.created], (numel(X.instances) - 1) * [1 1]);
            tc.verifySubstring(C.text_tr, 'bağlantılar planlanan = oluşan');
        end

        function testWrongRatioIsAFinding(tc)
            % a mechanism that turns one planet at another speed
            [P, X] = planOf('M1');
            A = gbd.cad.assemblyPlan(P);
            Y = X;
            k = find(strcmp({X.joints.instance}, instanceOf(P, 'planet')));
            Y.joints(k).turns = Y.joints(k).turns .* [1001 1000];
            cadProductReport(Y, tc.Folder);
            C = gbd.cad.compareProduct(A, tc.Folder, 'motion');
            odd = C.rows(~strcmp({C.rows.state}, 'pass'));
            tc.verifyEqual({odd.id, odd.state}, {'motion_turn', 'finding'});
            tc.verifySubstring(odd.reason_tr, instanceOf(P, 'planet'));
            tc.verifySubstring(odd.reason_en, 'does not turn at the ratios');
            % the propeller shaft at another speed: its pins are elsewhere
            Y = X;
            k = find(strcmp({X.joints.instance}, instanceOf(P, 'prop_shaft')));
            Y.joints(k).turns = [1001 1000];
            cadProductReport(Y, tc.Folder);
            C = gbd.cad.compareProduct(A, tc.Folder, 'motion');
            tc.verifyEqual(C.rows(strcmp({C.rows.id}, 'motion')).state, 'finding');
        end

        function testMissingJointAndTimeNeverPass(tc)
            [P, X] = planOf('M0');
            A = gbd.cad.assemblyPlan(P);
            gone = X.joints(1).name;
            cadProductReport(X, tc.Folder, {['^RGB-hareket;joint;' gone ';.*$'], '', ...
                ['^RGB-hareket;motion;' X.instances(2).name ';8\.3;.*$'], ''});
            C = gbd.cad.compareProduct(A, tc.Folder, 'motion');
            tc.verifyEqual({C.state, C.created}, {'finding', C.planned - 1});
            state = @(id) C.rows(strcmp({C.rows.id}, id)).state;
            tc.verifyEqual({state('joints'), state('motion'), state('motion_turn')}, ...
                {'finding', 'not_evaluated', 'not_evaluated'});
            tc.verifySubstring(C.rows(strcmp({C.rows.id}, 'joints')).reason_tr, gone);
        end
    end
end

function [P, X, L] = planOf(arch)
% The part plan of the design case, its moving assembly and the design, kept for the session.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, arch)
    res = designCase(arch);
    P = gbd.cad.partPlan(res);
    kept(arch) = {P, gbd.cad.assemblyPlan(P).motion, res.R.best};
end
c = kept(arch);
[P, X, L] = c{:};
end

function id = inputOf(P)
% The part the engine turns.
for id = {'pinion', 'quill', 'sun', 'sun1'}
    if any(strcmp({P.parts.id}, id{1}))
        break
    end
end
id = id{1};
end

function name = instanceOf(P, id)
name = [P.parts(strcmp({P.parts.id}, id)).file '.1'];
end

function w = speedsOf(P, X, id)
% The speeds of all instances of the parts with this id, with or without the digit of a stage.
w = [];
for p = P.parts(strcmp({P.parts.id}, id) | strcmp(regexprep({P.parts.id}, '\d$', ''), id))
    for q = X.instances(strcmp({X.instances.partId}, p.id))
        name = q.name;
        k = strcmp({X.ties.instance}, name);
        if any(k)
            name = X.ties(k).onto;
        end
        k = strcmp({X.joints.instance}, name);
        w(end + 1) = sum([X.joints(k).speed]); %#ok<AGROW>      0 for what is one with the housing
    end
end
end

function P = movedTo(P, X, t)
% The part plan with every instance where it stands at the time t.
M = gbd.cad.motionPlaces(X, t);
n = 0;
for k = 1:numel(P.parts)
    for j = 1:numel(P.parts(k).instances)
        n = n + 1;
        P.parts(k).instances(j).t = M(n, 10:12);
        P.parts(k).instances(j).phase = atan2d(M(n, 2), M(n, 1));
    end
end
end
