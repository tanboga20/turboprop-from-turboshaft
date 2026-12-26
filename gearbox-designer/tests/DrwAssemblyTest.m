classdef DrwAssemblyTest < matlab.unittest.TestCase
    %DRWASSEMBLYTEST The sheet of the whole gearbox (gbd.cad.drw.assemblySheet): its views, sizes,
    %   parts list and balloons, for the designs of designCase and, with a p behind the name,
    %   those of plainCase.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4', 'M1p', 'M4p'}
    end

    methods (Test)
        function testLastSheetIsTheAssembly(tc, arch)
            [s, P, D] = sheetOf(arch);
            tc.verifyEqual({s.kind, s.partId}, {'assembly', 'assembly'});
            tc.verifyEmpty(D.findings);
            tc.verifyEqual(s.id, [gbd.cad.asciiName(P.project) '-montaj']);
            tc.verifyTrue(any(s.scale == gbd.cad.drw.rules().scales));
            T = gbd.cad.bom(P, [], 'tr');
            tc.verifyEqual(s.title.mass, sum(T.mass_total_kg), 'RelTol', 1e-12);
            tc.verifyEqual({s.views(1).name, s.views(2).name}, {'section_A', 'end'});
            % the propeller looks at the end view, so it stands on the left of the section
            tc.verifyLessThan(s.views(2).origin(1), s.views(1).origin(1));
            tc.verifyEqual(s.views(2).origin(2), s.views(1).origin(2), 'AbsTol', 1e-9);
        end

        function testNothingOverlapsOrLeavesTheFrame(tc, arch)
            verifySheet(tc, sheetOf(arch));
        end

        function testListHasTheRowsOfTheParts(tc, arch)
            % the rows of gbd.cad.bom, bolts and pins among them; every text is on the sheet. The
            % sizes of the small parts are numbers, the class at the end of a bolt's is a name
            [s, P] = sheetOf(arch);
            T = gbd.cad.bom(P, [], 'tr');
            C = s.bom.cells;
            n = height(T);
            tc.verifyEqual(C(:, 1).', compose('%d', 1:size(C, 1)));
            tc.verifyEqual(C(1:n, 2:5), [regexprep(cellstr(T.part_no), '(?<=\d)\.(?=\d+ )', ','), cellstr(T.name), compose('%d', T.qty), cellstr(T.material)]);
            tc.verifyEqual(str2double(strrep(C(1:n, 6), ',', '.')), T.mass_each_kg, 'RelTol', 5.1e-4);
            tc.verifySize(C, [n 6]);
            tc.verifyTrue(all(ismember({P.layout.hardware.name_tr}, C(:, 3))));
            texts = {s.prims(strcmp({s.prims.layer}, 'table')).text};
            tc.verifyTrue(all(ismember([s.bom.heads(:); C(:)], texts)));
            % from the bottom up: the first item stands lowest, over the headings
            y = @(t) s.prims(find(strcmp({s.prims.text}, t) & strcmp({s.prims.layer}, 'table'), 1)).p(2);
            tc.verifyLessThan(y(s.bom.heads{3}), y(C{1, 3}));
            tc.verifyLessThan(y(C{1, 3}), y(C{end, 3}));
            tc.verifyEqual(s.tableRect(2), s.titleRect(4));
        end

        function testOneBalloonForEachRow(tc, arch)
            s = sheetOf(arch);
            tc.verifyEqual(sort([s.balloons.number]), 1:size(s.bom.cells, 1));
            rings = s.prims(strcmp({s.prims.layer}, 'balloon') & strcmp({s.prims.type}, 'circle'));
            tc.verifyNumElements(rings, numel(s.balloons));
            tc.verifyEqual(sort(vertcat(rings.p)), sort(vertcat(s.balloons.at)), 'AbsTol', 1e-9);
            numbers = s.prims(strcmp({s.prims.layer}, 'balloon') & strcmp({s.prims.type}, 'text'));
            tc.verifyEqual(sort(str2double({numbers.text})), 1:numel(s.balloons));
        end

        function testLinesOfTheBalloonsDoNotCross(tc, arch)
            s = sheetOf(arch);
            B = s.balloons;
            for i = 1:numel(B)
                for j = i + 1:numel(B)
                    tc.verifyFalse(cross2(B(i).at, B(i).target, B(j).at, B(j).target), ...
                        sprintf('%s: %d and %d', arch, B(i).number, B(j).number));
                end
            end
        end

        function testBalloonsPointIntoTheirParts(tc, arch)
            % the point lies in the section of that part and of no other one
            [s, P] = sheetOf(arch);
            for b = s.balloons
                v = s.views(strcmp({s.views.name}, b.view));
                at = (b.target - v.origin) / v.scale;
                m = v.mask;
                tc.verifyTrue(any(at(1) >= m(:, 1) & at(1) <= m(:, 3) & at(2) >= m(:, 2) & at(2) <= m(:, 4)), b.partId);
                in = cellfun(@(q) inpolygon(at(1), at(2), q(:, 1), q(:, 2)), v.hatch);
                p = P.parts(strcmp({P.parts.id}, b.partId));
                if isempty(p)
                    tc.verifyTrue(any(strcmp({P.layout.hardware.id}, b.partId)), b.partId);
                elseif strcmp(p.kind, 'bearing')
                    tc.verifyFalse(any(in), b.partId);          % a box without a hatch
                else
                    tc.verifyEqual(nnz(in), 1, b.partId);
                end
            end
        end

        function testSizesOfTheWhole(tc)
            [s, P] = sheetOf('M1');
            d = s.dims;
            tc.verifyTrue(all(startsWith({d.source}, 'parça planı: ')));
            tc.verifyTrue(all(cellfun(@isempty, {d.after})));
            has = @(x) any(abs([d.nominal] - x) < 1e-6);
            b = cell2mat(arrayfun(@gbd.cad.partBox, P.parts(strcmp({P.parts.kind}, 'housing')).', 'UniformOutput', false));
            tc.verifyTrue(has(max(b(:, 6)) - min(b(:, 3))), 'length of the housing with its bosses');
            axis = P.layout.axes(strcmp({P.layout.axes.name}, 'input')).xy;
            tc.verifyTrue(has(axis(2)), 'distance of the axes');
            p = P.parts(strcmp({P.parts.id}, 'prop_shaft'));
            flange = d(strcmp({d.kind}, 'diameter'));
            tc.verifyEqual(flange.nominal, p.params(strcmp({p.params.name}, 'flange_d')).value, 'RelTol', 1e-12);
            ends = [];
            for q = P.parts
                box = gbd.cad.partBox(q);
                for i = q.instances
                    ends = [ends, i.t(3) + box([3 6])]; %#ok<AGROW>
                end
            end
            tc.verifyTrue(has(max(ends) - min(ends)), 'length over the shafts');
        end

        function testIdlersOfM3GetASectionOfTheirOwn(tc)
            [s, P] = sheetOf('M3');
            v = s.views(strcmp({s.views.name}, 'section_B'));
            tc.assertNumElements(v, 1);
            idler = P.layout.axes(strcmp({P.layout.axes.name}, 'idler_1')).xy;
            tc.verifyEqual(v.offset, idler(1), 'AbsTol', 1e-9);
            tc.verifyEqual({s.balloons(ismember({s.balloons.partId}, {'idler_gear', 'idler_pinion'})).view}, {'section_B', 'section_B'});
            s = sheetOf('M1');
            tc.verifyFalse(any(strcmp({s.views.name}, 'section_B')));
        end

        function testLengthsEndAtDrawnEdges(tc, arch)
            % a length across section A starts and ends where the sheet has an edge, and its
            % extension lines begin there
            s = sheetOf(arch);
            v = s.views(strcmp({s.views.name}, 'section_A'));
            q = arrayfun(@(e) reshape(e.p.', 1, 4), v.outline(strcmp({v.outline.type}, 'line') & strcmp({v.outline.style}, 'visible')), ...
                'UniformOutput', false);
            q = vertcat(q{:});
            q = q(abs(q(:, 1) - q(:, 3)) < 1e-9, :);       % the edges across the axis
            d = s.dims(strcmp({s.dims.view}, 'section_A') & strcmp({s.dims.dir}, 'h'));
            tc.assertNumElements(d, 2);
            for p = reshape([vertcat(d.a); vertcat(d.b)], 4, 2).'
                on = abs(q(:, 1) - p(1)) < 1e-6;
                tc.verifyTrue(any(abs(min(q(on, [2 4]), [], 2) - p(2)) < 1e-6), sprintf('%s: %g %g', arch, p));
            end
        end

        function testPlanetInThePlaneOfTheSection(tc)
            % five planets: one stands under the axis; four: the stage is turned and a note says so
            for arch1 = {'M1', 'M4'}
                [s, P] = sheetOf(arch1{1});
                n = P.parts(strcmp({P.parts.id}, 'planet')).qty;
                b = s.balloons(strcmp({s.balloons.partId}, 'planet'));
                tc.verifyEqual(b.view, 'section_A');
                tc.verifyEqual(any(strcmp(s.notes, gbd.ui.str('drwsheet_note_stage_turned', 'tr'))), mod(n, 2) == 0, arch1{1});
            end
        end

        function testSmallPartsShowInTheSection(tc)
            % bolt, nut, washer, dowel, ring pin and snap ring, the pin of a bearing ring, screw and
            % insert before a liner: each row points to its own piece
            [s, P] = sheetOf('M1');
            v = s.views(1);
            for h = P.layout.hardware
                b = s.balloons(strcmp({s.balloons.partId}, h.id));
                tc.assertNumElements(b, 1, h.id);
                at = (b.target - v.origin) / v.scale;
                in = cellfun(@(q) inpolygon(at(1), at(2), q(:, 1), q(:, 2)), v.hatch);
                tc.verifyFalse(any(in), [h.id ' lies in the cut face of a part']);
            end
            tc.verifyTrue(any(strcmp(s.notes, gbd.ui.str('drwsheet_note_pins_turned', 'tr'))));
        end

        function testThreadOfALongBoltEndsAtALine(tc)
            % a bolt of ISO 4014 shows where its plain shank ends: M8 x 90 has 22 mm of thread
            [s, P] = sheetOf('M1');
            k = strcmp({P.layout.hardware.id}, 'joint_bolt');
            before = s.views(1).added;
            [P.layout.hardware(k).size, P.layout.hardware(k).standard] = deal('M8 x 90 - 10.9', 'ISO 4014');
            t = gbd.cad.drawingPlan(P, struct('res', designCase('M1'), 'lang', 'tr', 'include', {{'assembly'}})).sheets;
            after = t.views(1).added;
            new = after(~ismember(round(after, 6), round(before, 6), 'rows'), :);
            across = unique(round(new(abs(new(:, 1) - new(:, 3)) < 1e-9, 1), 6));      % its thread from the shank to the end
            tc.verifyEqual(diff(across), 22, 'AbsTol', 1e-5);
            tc.verifySubstring(t.bom.cells{numel(P.parts) + 1, 3}, '22 mm');
        end

        function testRepresentativeBearingsAreNamed(tc)
            [s, P] = sheetOf('M1');
            brg = [P.parts.representative];
            tc.assertTrue(any(brg));
            tc.verifyTrue(all(endsWith(s.bom.cells([brg, false(1, size(s.bom.cells, 1) - numel(brg))], 3), '(temsili)')));
            tc.verifyTrue(any(strcmp(s.notes, gbd.ui.str('drwsheet_note_representative', 'tr'))));
        end

        function testNamesAndNumbersInTheLanguageOfTheSheet(tc)
            % a class is a name and keeps its point ('10.9'); sizes and speeds are numbers, and the
            % small parts say what they are made of
            [s, P] = sheetOf('M1');
            E = gbd.cad.drawingPlan(P, struct('res', designCase('M1'), 'lang', 'en', 'include', {{'assembly'}})).sheets;
            small = numel(P.parts) + (1:6);
            tc.verifyTrue(startsWith(s.bom.cells{small(1), 2}, 'ISO 4017 M') && endsWith(s.bom.cells{small(1), 2}, ' - 10.9'));
            tc.verifyTrue(endsWith(E.bom.cells{small(1), 2}, ' - 10.9'));
            for c = {s, E}
                texts = strjoin([c{1}.notes, c{1}.bom.cells(:).', {c{1}.prims.text}], ' | ');
                tc.verifyEmpty(regexp(texts, '(?: - |sınıf\w* |class )\d+,\d', 'match'));
            end
            tc.verifyTrue(any(startsWith(s.notes, 'Giriş mili 22.000 rpm')), strjoin(s.notes, ' '));
            tc.verifyTrue(any(startsWith(E.notes, 'The input shaft turns at 22,000 rpm')), strjoin(E.notes, ' '));
            material = find(strcmp(s.bom.heads, 'Malzeme'));
            tc.verifyEqual(s.bom.cells(small, material).', {'Çelik, sınıf 10.9 (ISO 898-1)', 'Çelik, sınıf 10 (ISO 898-2)', ...
                'Çelik, sertlik 300 HV', 'Çelik, A tipi, 550–650 HV30', 'Çelik, A tipi, 550–650 HV30', ...
                'Çelik (alaşımı ve sertliği seçilmedi)'});
        end

        function testMassOfTheTitleBlockIsExplained(tc, arch)
            % the mass of the sheet is the sum of its list, and a note says what is not in it
            [s, P] = sheetOf(arch);
            T = gbd.cad.bom(P, [], 'tr');
            tc.verifyEqual(s.title.mass, sum(T.mass_total_kg), 'RelTol', 1e-12);
            tc.verifyTrue(any(strcmp(s.notes, gbd.ui.str('drwsheet_note_mass', 'tr'))));
        end

        function testEnglishSheet(tc)
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            D = gbd.cad.drawingPlan(P, struct('res', res, 'lang', 'en', 'include', {{'assembly'}}));
            tc.assertNumElements(D.sheets, 1);
            s = D.sheets;
            verifySheet(tc, s);
            tc.verifyEqual(s.title.name, 'Gearbox assembly');
            tc.verifyEqual(s.bom.heads{3}, 'Name');
            tc.verifyEqual(s.bom.cells(1:numel(P.parts), 3).', {P.parts.name_en});
            texts = [s.notes, s.bom.cells(:).'];
            tc.verifyFalse(any(contains(texts, {'ç', 'ş', 'ğ', 'ı', 'İ'})));
            tc.verifyTrue(all(cellfun(@(t) isempty(notationLeaks(t)), s.notes)));
        end

        function testBalloonsOfManyParts(tc)
            % places next to each other, none for a part twice, no lines that cross, and the places
            % kept free stay free
            rng(3);
            t = [200 * rand(40, 1), 100 * rand(40, 1)];
            keep = [50 120];
            at = gbd.cad.drw.balloons(t, [0 0 200 100], 10, 4, keep);
            tc.verifySize(at, [40 2]);
            far = hypot(at(:, 1) - at(:, 1).', at(:, 2) - at(:, 2).') + 100 * eye(40);
            tc.verifyGreaterThan(min(far(:)), 13.9);
            tc.verifyGreaterThan(min(abs(at(:, 1) - keep), [], 'all'), 5);
            tc.verifyTrue(all(at(:, 2) < -5 | at(:, 2) > 105));
            for i = 1:40
                for j = i + 1:40
                    tc.verifyFalse(cross2(at(i, :), t(i, :), at(j, :), t(j, :)));
                end
            end
        end
    end
end

function [s, P, D] = sheetOf(arch)
% The assembly sheet of a design in Turkish, laid out once in a session.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, arch)
    if endsWith(arch, 'p')
        res = plainCase(arch(1:end - 1));
    else
        res = designCase(arch);
    end
    P = gbd.cad.partPlan(res);
    D = gbd.cad.drawingPlan(P, struct('res', res, 'include', {{'assembly'}}));
    kept(arch) = {D, P};
end
both = kept(arch);
[D, P] = both{:};
s = D.sheets(end);
end

function yes = cross2(a, b, c, d)
% The lines a-b and c-d cross between their ends.
side = @(p, q, r) (q(1) - p(1)) * (r(2) - p(2)) - (q(2) - p(2)) * (r(1) - p(1));
yes = side(a, b, c) * side(a, b, d) < -1e-9 && side(c, d, a) * side(c, d, b) < -1e-9;
end
