classdef CadOilScriptTest < matlab.unittest.TestCase
    %CADOILSCRIPTTEST The CATIA scripts of a gearbox with its oil system: round bars and holes at
    %   any slant, bent tubes, and the parts of the oil system (gbd.cad.vbs.partScript,
    %   gbd.cad.partBox). No CATIA is needed; that it builds them is CatiaOilTest's.

    properties (TestParameter)
        code = {'M1', 'M2'}
    end

    methods (Test)
        function testEveryDrillCreatedOnce(tc, code)
            P = planOf(code);
            routine = struct('Rod', 'RodBetween', 'Drill', 'DrillBetween', 'Rib', 'TubeAlong', 'Slot', 'TubeAlong');
            n = 0;
            for p = P.parts
                [txt, data] = gbd.cad.vbs.partScript(p);
                for f = p.features(ismember({p.features.type}, fieldnames(routine)))
                    say = regexp(txt, [routine.(f.type) ' ' regexptranslate('escape', gbd.cad.vbs.lit(f.name)) ', '], 'match');
                    tc.verifyNumElements(say, 1, [p.id ' ' f.name]);
                    n = n + 1;
                end
                tc.verifyEmpty(regexp([txt data], 'NaN|Inf', 'once'), p.id);
            end
            tc.verifyGreaterThan(n, 100);
        end

        function testNumbersOfABarReadBack(tc)
            P = planOf('M1');
            p = P.parts(strcmp({P.parts.id}, 'housing_front'));
            txt = gbd.cad.vbs.partScript(p);
            for f = p.features(ismember({p.features.type}, {'Rod', 'Drill'}))
                t = regexp(txt, ['Between ' gbd.cad.vbs.lit(f.name) ', Array\(([^)]*)\), Array\(([^)]*)\), (\S+)\r'], 'tokens', 'once');
                x = cellfun(@(s) str2double(strsplit(s, ', ')), t, 'UniformOutput', false);
                tc.verifyEqual([x{:}], [f.args.from, f.args.to, f.args.d], 'AbsTol', 1e-7, f.name);
            end
        end

        function testTubeHasARadiusForEveryCorner(tc)
            P = planOf('M1');
            for p = P.parts(strcmp({P.parts.kind}, 'tube'))
                [txt, data] = gbd.cad.vbs.partScript(p);
                for f = p.features(ismember({p.features.type}, {'Rib', 'Slot'}))
                    call = sprintf('TubeAlong "%s", PointsOf("%s"), BendsOf("%s"), %s, ', f.name, f.name, f.name, gbd.cad.vbs.num(f.args.d));
                    cut = regexp(txt, [regexptranslate('escape', call) '(True|False)\r'], 'tokens');
                    tc.assertNumElements(cut, 1, [p.id ' ' f.name]);
                    tc.verifyEqual(cut{1}, {char(string(strcmp(f.type, 'Slot')).replace(["true" "false"], ["True" "False"]))});
                    row = str2double(cadTable(data, f.name));
                    tc.verifyEqual(row(:, 4:6), f.args.path, 'AbsTol', 1e-7, p.id);
                    tc.verifyEqual(row(2:end - 1, 13), reshape(f.args.r, [], 1), 'AbsTol', 1e-7, p.id);
                    tc.verifyTrue(all(isnan(row([1 end], 13))), p.id);
                end
                tc.verifySubstring(txt, 'TubeAlong "Bore"');
            end
        end

        function testBoxOfTheOilParts(tc, code)
            % the box in closed form against points on the skins of the parts
            P = planOf(code);
            for p = P.parts([P.parts.group] == 5)
                X = oilPoints(p, 0.5);
                b = gbd.cad.partBox(p);
                tc.verifyLessThanOrEqual(max([b(1:3) - min(X), max(X) - b(4:6)]), 1e-3, p.id);
                tc.verifyLessThanOrEqual(max([min(X) - b(1:3), b(4:6) - max(X)]), 0.35, p.id);
            end
            % the ribs of the oilways count in the box of the housing
            h = P.parts(strcmp({P.parts.id}, 'housing_rear'));
            bare = h;
            bare.features = h.features(~strcmp({h.features.type}, 'Rod'));
            [b, c] = deal(gbd.cad.partBox(h), gbd.cad.partBox(bare));
            tc.verifyTrue(all(b(1:3) <= c(1:3)) && all(b(4:6) >= c(4:6)) && any(b ~= c));
        end

        function testBoxOfABarAtASlant(tc)
            % by hand: a bar of 6 mm from [0 0 0] to [30 0 40] stands 3 x 0.8 mm out along x at its
            % ends, 3 x 0.6 mm along z and 3 mm along y
            p = gbd.cad.newPart('bar', 'housing');
            p.features = struct('name', 'OilRib_1', 'type', 'Rod', 'body', 'PartBody', 'count', 1, ...
                'args', struct('from', [0 0 0], 'to', [30 0 40], 'd', 6));
            tc.verifyEqual(gbd.cad.partBox(p), [-2.4 -3 -1.8 32.4 3 41.8], 'AbsTol', 1e-12);
        end
    end
end

function P = planOf(code)
persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, code)
    kept(code) = gbd.cad.partPlan(designCase(code), struct('lube', true));
end
P = kept(code);
end
