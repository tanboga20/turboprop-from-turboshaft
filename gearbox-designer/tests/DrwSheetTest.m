classdef DrwSheetTest < matlab.unittest.TestCase
    %DRWSHEETTEST The drawing plan of the parts (gbd.cad.drawingPlan): their views, dimensions,
    %   tolerance frames and signs, and the layout of their sheets.
    %
    %   The sheets of every part of every architecture are checked by what is drawn on them, in
    %   mm on the paper, without the prices of the layout. The designs are those of designCase.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)

        % ---- the sheets
        function testEveryMadePartHasASheet(tc, arch)
            [D, P] = plan(arch);
            made = P.parts(strcmp({P.parts.make_buy}, 'make'));
            tc.verifyEqual({D.sheets.partId}, {made.id});
            tc.verifyEqual({D.sheets.id}, {made.file});
            tc.verifyFalse(any(strcmp({made.kind}, 'bearing')));
            tc.verifyEqual(numel(unique({D.sheets.id})), numel(D.sheets));
            tc.verifyEmpty(D.findings);
            for s = D.sheets
                p = P.parts(strcmp({P.parts.id}, s.partId));
                tc.verifyEqual({s.title.partNo, s.title.name, s.title.mass, s.title.scale}, ...
                    {p.partNo, p.name_tr, p.mass_kg, s.scaleText});
                tc.verifyEqual(s.paper, struct('A3', [420 297], 'A2', [594 420], 'A1', [841 594]).(s.size));
                tc.verifyEqual(s.catiaPaper, struct('A3', 5, 'A2', 4, 'A1', 3).(s.size));
            end
        end

        function testScaleFromTheSeries(tc, arch)
            D = plan(arch);
            R = gbd.cad.drw.rules();
            for s = D.sheets
                tc.verifyTrue(any(s.scale == R.scales), s.partId);
                tc.verifyEqual([s.views.scale], repmat(s.scale, 1, numel(s.views)), s.partId);
            end
        end

        function testViewsStandInFirstAngleProjection(tc, arch)
            % the end view on the axis of the section; what is seen from the left stands on the
            % right. Every planned view is there, with its place and its cut
            [D, P] = plan(arch);
            for s = D.sheets
                p = P.parts(strcmp({P.parts.id}, s.partId));
                V = s.views;
                tc.verifyEqual({V.name}, {gbd.cad.drw.viewsOf(p).name}, s.partId);
                tc.verifyEqual([V.main], [true, false(1, numel(V) - 1)]);
                main = V(1);
                e = V(strcmp({V.name}, 'end'));
                tc.verifyEqual(e.origin(2), main.origin(2), 'AbsTol', 1e-9, s.partId);
                toViewer = cross(e.hv(1:3), e.hv(4:6));          % from the part to the eye
                tc.verifyEqual(sign(e.origin(1) - main.origin(1)), -toViewer(3), s.partId);
                tc.verifyEqual(main.hv(1:3), [0 0 1]);
                tc.verifyEqual(main.hv(4:6), e.hv(4:6), 'AbsTol', 1e-12);
                for v = V(~cellfun(@isempty, {V.parent}))
                    tc.verifyTrue(any(strcmp({V.name}, v.parent)));
                    tc.verifySize(v.cut, [2 2]);
                end
                for v = V
                    tc.verifyTrue(all(isfinite([v.origin, v.box])), s.partId);
                    tc.verifyNotEmpty(v.outline);
                end
            end
        end

        function testMainViewFillsTheSheet(tc, arch)
            % the views fill two fifths of what title block, table and notes leave, or the part
            % is drawn in full size, or no sheet that was tried does better; no wall is thinner
            % than 2.5 mm on the paper
            D = plan(arch);
            for s = D.sheets
                area = @(r) (r(3) - r(1)) * (r(4) - r(2));
                left = area(s.area) - area(s.titleRect) - area(s.noteRect);
                if ~isempty(s.tableRect)
                    left = left - area(s.tableRect);
                end
                b = vertcat(s.views(1:2).box);
                both = area([min(b(:, 1:2)), max(b(:, 3:4))]);
                for v = s.views(3:end)
                    both = both + area(v.box);
                end
                tc.verifyLessThanOrEqual(s.fill, both / left + 1e-9, s.partId);
                tc.log(1, sprintf('%s %s %s %s: %.2f', arch, s.partId, s.size, s.scaleText, s.fill));
                aim = gbd.cad.drw.rules().mm.main_view_fill;
                if s.scale < 1 && s.fill < aim
                    last = s.tried(end);
                    tc.verifyTrue(strcmp(last.size, 'A1') || last.clear && last.scale >= 1, s.partId);
                    t = s.tried([s.tried.clear]);
                    tc.verifyTrue(all([t.fill] < aim), s.partId);
                    tc.verifyTrue(all([t.fill] <= 1.25 * s.fill + 1e-9), s.partId);
                end
                % a wall of less than 2.5 mm only where no sheet has room for a larger scale
                d = s.dims(strcmp({s.dims.kind}, 'linear'));
                if any([s.tried.clear])
                    tc.verifyGreaterThanOrEqual(max(2, min([d.nominal])) * s.scale, 2.5 - 1e-9, s.partId);
                end
            end
        end

        function testNothingOutsideTheDrawingArea(tc, arch)
            D = plan(arch);
            for s = D.sheets
                a = s.area + [-1 -1 1 1] * 1e-6;
                b = gbd.cad.drw.bounds(drawn(s));
                for v = s.views
                    b(end + 1, :) = v.box; %#ok<AGROW>
                end
                for d = s.dims
                    b(end + 1, :) = textBox(d); %#ok<AGROW>
                end
                tc.verifyTrue(all(b(:, 1) >= a(1) & b(:, 2) >= a(2) & b(:, 3) <= a(3) & b(:, 4) <= a(4)), s.partId);
            end
        end

        function testNoOverlapOnAnySheet(tc, arch)
            % the blocks of a sheet, then every text, frame and sign with each other, with the
            % part and with the lines of the dimensions and leaders
            D = plan(arch);
            for s = D.sheets
                [boxes, names] = signs(s);
                blocks = [s.titleRect; s.tableRect; s.noteRect; vertcat(s.views.box)];
                tc.verifyEmpty(pairs(blocks, blocks, true), [s.partId ': blocks']);
                hit = pairs(boxes, boxes, true);
                tc.verifyEmpty(hit, sprintf('%s: %s', s.partId, strjoin(names(hit), ' / ')));

                % outside the part; what belongs to a bore that no line leads out of stands inside
                % the hollow part, clear of the cut faces
                [body, faces] = deal(zeros(0, 4));
                for v = s.views
                    body = [body; v.mask * v.scale + v.origin([1 2 1 2])]; %#ok<AGROW>
                    for q = v.hatch
                        faces = [faces; ([min(q{1}), max(q{1})] * v.scale + v.origin([1 2 1 2]))]; %#ok<AGROW>
                    end
                end
                isBore = arrayfun(@(d) strcmp(d.place{1}, 'bore'), s.dims);
                isIn = arrayfun(@(d) strcmp(d.place{1}, 'in'), s.dims);
                ofBore = arrayfun(@(m) m.dim > 0 && isBore(max(m.dim, 1)), s.marks);
                inside = [isBore, ofBore, false(1, numel(names) - numel(isBore) - numel(ofBore))];
                exempt = [isIn, false(1, numel(names) - numel(isIn))];
                for k = 1:2
                    which = {find(~inside & ~exempt), find(inside)};
                    against = {body, faces};
                    hit = pairs(boxes(which{k}, :), against{k}, false);
                    tc.verifyEmpty(hit, sprintf('%s on the part: %s', s.partId, strjoin(names(which{k}(hit(:, 1))), ' ')));
                end

                [lines, owner] = strokes(s);
                for k = 1:size(boxes, 1)
                    for j = find(~strcmp(owner, names{k}))
                        tc.verifyFalse(runsInto(lines(j, :), boxes(k, :)), ...
                            sprintf('%s: the line of %s runs through %s', s.partId, owner{j}, names{k}));
                    end
                end
            end
        end

        function testLeadersOfSurfacesKeepClearOfDimensionLines(tc, arch)
            % a leader that ends on a dimension line would say that the frame is of the axis; an
            % axis frame ends there, in line with it. A face is met from the side, 2 mm will do
            [D, P] = plan(arch);
            for s = D.sheets
                S = P.parts(strcmp({P.parts.id}, s.partId)).surfaces;
                for m = s.marks(strcmp({s.marks.kind}, 'frame'))
                    tip = m.leader(end, :);
                    d = s.dims(strcmp({s.dims.kind}, 'diameter') & strcmp({s.dims.dir}, 'v') & strcmp({s.dims.view}, m.view));
                    far = Inf;
                    for q = d
                        y = sort(q.tips(:, 2));
                        far = min(far, hypot(q.tips(1) - tip(1), max([0, y(1) - tip(2), tip(2) - y(2)])));
                    end
                    if ~isempty(m.frames) && strcmp(m.frames(1).zone, 'dia')
                        tc.verifyLessThan(far, 1e-6, [s.partId ' ' m.surfaceId]);
                    else
                        isFace = isnan(S(strcmp({S.id}, m.surfaceId)).d);
                        tc.verifyGreaterThan(far, 3.9 - 2 * isFace, [s.partId ' ' m.surfaceId]);
                    end
                end
            end
        end

        function testSheetGrowsWhenItDoesNotFit(tc)
            % a shaft of 120, 1400 and 40000 mm: a larger sheet, then a finding
            P = plan1(shaftOf(120));
            tc.verifyEqual(P.sheets.size, 'A3');
            tc.verifyEmpty(P.findings);
            a = P.sheets;
            P = plan1(shaftOf(1400));
            tc.verifyEmpty(P.findings);
            tc.verifyLessThan(P.sheets.scale, a.scale);
            tc.verifyGreaterThan(P.sheets.paper(1), a.paper(1));
            P = plan1(shaftOf(40000));
            tc.verifyEqual(P.sheets.size, 'A1');
            tc.verifyEqual({P.findings.code}, {'sheet_overflow'});
            tc.verifySubstring(P.findings.msg_tr, 'A1');
            tc.verifySubstring(P.findings.msg_en, '1:20');
            tc.verifyNotEmpty(P.sheets.prims);
        end

        % ---- what is on them
        function testTurnedPartsFullyDimensionedAndNothingTwice(tc, arch)
            % the steps of the outside and the ends of the seats are the nodes, the lengths the
            % edges of a graph: a tree reaches every node, and by one way only. Every diameter of
            % the outside and of the bore is given
            [D, P] = plan(arch);
            for s = D.sheets
                p = P.parts(strcmp({P.parts.id}, s.partId));
                if any(strcmp(p.kind, {'carrier', 'housing'}))
                    continue
                end
                d = s.dims(strcmp({s.dims.view}, 'section_A') & strcmp({s.dims.dir}, 'h'));
                zz = zeros(0, 2);
                for q = d
                    zz(end + 1, :) = [q.a(1), q.b(1)]; %#ok<AGROW>
                    tc.verifyEqual(q.nominal, abs(diff(zz(end, :))), 'AbsTol', 1e-9);
                end
                [r, z] = corners(p);
                nodes = uniquetol(z, 1e-6, 'DataScale', 1);
                given = uniquetol(zz(:), 1e-6, 'DataScale', 1);
                tc.verifyTrue(all(min(abs(nodes - given.'), [], 2) < 1e-6), [s.partId ': a step without a length']);
                parts = conncomp(graph(at(given, zz(:, 1)), at(given, zz(:, 2))));
                tc.verifyEqual(max(parts), 1, [s.partId ': lengths that hang in the air']);
                tc.verifyEqual(size(zz, 1), numel(given) - 1, [s.partId ': a length twice']);

                across = s.dims(strcmp({s.dims.kind}, 'diameter'));
                sizes = [across.nominal];
                if ~isempty(p.gear)
                    r(abs(r - p.gear.da / 2) < 1e-6) = p.gear.da / 2;
                end
                for R = uniquetol(r, 1e-6, 'DataScale', 1).'
                    tc.verifyTrue(any(abs(sizes - 2 * R) < 1e-6), sprintf('%s: no diameter %.4g', s.partId, 2 * R));
                end
                plain = sizes(cellfun(@isempty, {across.after}));
                tc.verifyEqual(numel(uniquetol(plain, 1e-9)), numel(plain), [s.partId ': a diameter twice']);
            end
        end

        function testEveryDimensionTracedToThePlan(tc, arch)
            [D, P] = plan(arch);
            for s = D.sheets
                p = P.parts(strcmp({P.parts.id}, s.partId));
                known = [{p.params.name}, {p.surfaces.id}, {p.features.name}];
                tc.verifyEqual(numel(unique({s.dims.id})), numel(s.dims));
                for d = s.dims
                    tc.verifyTrue(startsWith(d.source, 'parça planı: '), [s.partId ' ' d.id]);
                    names = strsplit(extractAfter(d.source, ': '), ', ');
                    tc.verifyTrue(all(ismember(names, known)), [s.partId ' ' d.id ': ' d.source]);
                    tc.verifyGreaterThan(d.nominal, 0);
                    digits = 2 + endsWith(d.after, '(TEMEL)');
                    tc.verifyEqual(d.text, [d.before gbd.cad.drw.fmtValue(round(d.nominal, digits), 'tr') d.after]);
                end
            end
        end

        function testEveryProposalIsDrawnOnce(tc, arch)
            % classes on the diameters; frames, finishes and datums as signs. Surfaces that are
            % alike share one: their keys are named
            D = plan(arch);
            for s = D.sheets
                T = s.proposals;
                splines = T.classes(strcmp({T.classes.kind}, 'spline_class'));
                tc.verifyEqual(sort({s.callouts.surfaceId}), sort({splines.surfaceId}), s.partId);
                tc.verifyEqual(sort([{s.frames.key}, s.frames.also]), sort({T.frames.key}), s.partId);
                tc.verifyEqual(sort([{s.surfaceSymbols.key}, s.surfaceSymbols.also]), sort({T.surfaces.key}), s.partId);
                tc.verifyEqual({s.datumSymbols.letter}, {T.datums.letter}, s.partId);
                for f = T.fits
                    on = arrayfun(@(d) strcmp(d.kind, 'diameter') && any(strcmp(d.surfaceId, f.surfaceId)) ...
                        && ~isempty(d.after), s.dims);
                    tc.verifyEqual(nnz(on), 1, f.key);
                    tc.verifyEqual(strtrim(s.dims(on).after), f.class, f.key);
                    tc.verifyNotEmpty(s.dims(on).ruleId, f.key);
                end
                tc.verifyFalse(any(cellfun(@isempty, [{s.frames.ruleId}, {s.surfaceSymbols.ruleId}])));
            end
        end

        function testFitsAppearOnSeatDiameters(tc)
            % the journals of the pinion: the class of the rule after the diameter
            [D, P] = plan('M1');
            s = D.sheets(strcmp({D.sheets.partId}, 'pinion'));
            p = P.parts(strcmp({P.parts.id}, 'pinion'));
            seats = p.surfaces(strcmp({p.surfaces.type}, 'bearing_seat_shaft'));
            tc.verifyNotEmpty(seats);
            for q = seats
                d = s.dims(arrayfun(@(d) any(strcmp(d.surfaceId, q.id)), s.dims));
                f = s.proposals.fits(strcmp({s.proposals.fits.surfaceId}, q.id));
                tc.verifyEqual(d.text, sprintf('Ø%s %s', gbd.cad.drw.fmtValue(q.d, 'tr'), f.class));
                tc.verifyTrue(any(strcmp(d.ruleId, {s.proposals.fits.ruleId})));
            end
        end

        function testGearSheetHasGearDataTable(tc)
            D = plan('M1');
            P = gbd.cad.partPlan(designCase('M1'));
            s = D.sheets(strcmp({D.sheets.partId}, 'gear'));
            g = P.parts(strcmp({P.parts.id}, 'gear')).gear;
            of = @(key) s.gearTable(strcmp({s.gearTable.label_tr}, gbd.ui.str(['drwsheet_gear_' key], 'tr'))).value;
            tr = @(x) gbd.cad.drw.fmtValue(round(x, 3), 'tr');
            tc.verifyEqual({of('z'), of('mn'), of('beta'), of('x')}, {'112', '2 mm', '15° sol', '0'});
            tc.verifyEqual({of('d'), of('da'), of('df')}, {[tr(g.d) ' mm'], ['(' tr(g.da) ' mm)'], [tr(g.df) ' mm']});
            pinion = P.parts(strcmp({P.parts.id}, 'pinion'));
            tc.verifyEqual({of('mate'), of('mate_z')}, {pinion.partNo, '31'});
            tc.verifyEqual(of('centre'), [tr((g.d + pinion.gear.d) / 2) ' mm']);
            tc.verifyEqual(of('class'), s.proposals.classes.class);
            texts = {s.prims(strcmp({s.prims.layer}, 'table')).text};
            tc.verifyTrue(all(ismember({s.gearTable.value}, texts)));
            % a shaft has no table
            tc.verifyEmpty(D.sheets(strcmp({D.sheets.partId}, 'prop_shaft')).gearTable);
        end

        function testBaseTangentLength(tc)
            % over k teeth: k - 1 base pitches and the tooth thickness on the base circle, in the
            % plane across the teeth, times the cosine of the base helix angle
            P = gbd.cad.partPlan(designCase('M1'));
            for id = {'gear', 'sun'}
                p = P.parts(strcmp({P.parts.id}, id{1}));
                g = p.gear;
                T = gbd.cad.drw.proposals(p);
                G = gbd.cad.drw.gearTable(p, P, T, 'en');
                k = [];
                for q = G
                    n = regexp(q.label_en, '^Base tangent length over (\d+) teeth, no backlash$', 'tokens', 'once');
                    if ~isempty(n)
                        [k, W] = deal(str2double(n{1}), sscanf(q.value, '%f'));
                    end
                end
                tc.assertNotEmpty(k, id{1});
                at = atan(tand(g.alpha_n) / cosd(g.beta));
                mt = g.mn / cosd(g.beta);
                s = mt * (pi / 2 + 2 * g.x * tand(g.alpha_n));
                sb = g.db * (s / g.d + tan(at) - at);
                bb = atan(tand(g.beta) * cos(at));
                tc.verifyEqual(W, ((k - 1) * pi * mt * cos(at) + sb) * cos(bb), 'AbsTol', 6e-4, id{1});
                % the gauge touches between root and tip
                r = hypot(g.db / 2, W / cos(bb) / 2);
                tc.verifyGreaterThan(r, g.df / 2);
                tc.verifyLessThan(r, g.da / 2);
            end
        end

        function testBasicDimensionsGoWithPositionFrames(tc)
            D = plan('M1');
            s = D.sheets(strcmp({D.sheets.partId}, 'carrier'));
            tc.assertTrue(any(strcmp({s.frames.characteristic}, 'position')));
            d = s.dims(contains({s.dims.source}, 'pin_circle_d') & strcmp({s.dims.view}, 'end'));
            tc.verifyTrue(endsWith(d.text, ' (TEMEL)'));
            tc.verifyTrue(any(startsWith({s.dims.text}, '5× Ø')));
            % without the frame the size is an ordinary one
            keys = {s.proposals.frames(strcmp({s.proposals.frames.characteristic}, 'position')).key};
            off = struct('key', keys, 'remove', true);
            D = plan1('M1', struct('include', {{'carrier'}}, 'overrides', off));
            tc.verifyFalse(any(strcmp({D.sheets.frames.characteristic}, 'position')));
            tc.verifyFalse(any(endsWith({D.sheets.dims.text}, '(TEMEL)')));
        end

        function testOneHoleOfItsOwn(tc)
            % the user gives the third pin hole another class: four share the callout, the third
            % is a note
            D = plan1('M1', struct('include', {{'carrier'}}, 'overrides', struct('key', 'carrier/pin_bore_3/fit', 'class', 'H7')));
            tc.verifyEqual(nnz(startsWith({D.sheets.dims.text}, '4× Ø')), 1);
            note = D.sheets.notes(contains(D.sheets.notes, 'pim deliği 3'));
            tc.assertNumElements(note, 1);
            tc.verifySubstring(note{1}, 'H7, ');
            tc.verifySubstring(note{1}, lower(gbd.ui.str('choice_gdt_characteristic_position', 'tr')));
            tc.verifyEmpty(notationLeaks(note{1}));
        end

        function testOverrideReachesTheSheet(tc)
            D = plan1('M1', struct('include', {{'planet_pin'}}, 'overrides', struct('key', 'planet_pin/seat_a/fit', 'class', 'r6')));
            on = arrayfun(@(d) any(strcmp(d.surfaceId, 'seat_a')), D.sheets.dims);
            tc.verifyTrue(endsWith(D.sheets.dims(on).text, ' r6'));
            tc.verifyEqual(D.sheets.proposals.fits(1).origin, 'kullanıcı');
        end

        % ---- the texts
        function testFirstAngleSymbolAndStandardNote(tc)
            D = plan('M1');
            R = gbd.cad.drw.rules();
            for s = D.sheets
                title = s.prims(strcmp({s.prims.layer}, 'title'));
                tc.verifyEqual(nnz(strcmp({title.type}, 'circle')), 2, s.partId);
                tc.verifyTrue(any(strcmp({title.text}, gbd.ui.str(['drwtitle_standard_' lower(R.standard)], 'tr'))));
            end
        end

        function testDisclaimerInBothLanguages(tc)
            for lang = {'tr', 'en'}
                D = plan1('M4', struct('lang', lang{1}, 'include', {{'planet_pin', 'ring'}}));
                for s = D.sheets
                    tc.verifyEqual(s.lang, lang{1});
                    tc.verifyTrue(any(strcmp({s.prims.text}, gbd.ui.str('drwtitle_disclaimer', lang{1}))));
                end
            end
            tc.verifyError(@() plan1('M4', struct('lang', 'de')), 'gbd:ui:lang');
        end

        function testDecimalSignFollowsTheSheetLanguage(tc)
            sign = struct('tr', ',', 'en', '.');
            other = struct('tr', '.', 'en', ',');
            for lang = {'tr', 'en'}
                D = plan1('M1', struct('lang', lang{1}, 'include', {{'pinion'}}));
                s = D.sheets;
                values = arrayfun(@(f) f.cells{2}, s.frames, 'UniformOutput', false);
                tc.verifyTrue(all(contains(values, ['0' sign.(lang{1})])));
                texts = [values, {s.dims.text}, {s.gearTable.value}];
                tc.verifyFalse(any(contains(texts, other.(lang{1}))));
                drawnTexts = {s.prims(strcmp({s.prims.layer}, 'gdt')).text};
                tc.verifyTrue(all(ismember(values, drawnTexts)));
            end
        end

        function testNotesCarryWhatTheViewsDoNot(tc)
            D = plan('M1');
            P = gbd.cad.partPlan(designCase('M1'));
            text = @(id) strjoin(D.sheets(strcmp({D.sheets.partId}, id)).notes, ' ');
            tc.verifySubstring(text('prop_shaft'), sprintf('%g × 45°', gbd.cad.rule('shaft_edge_chamfer')));
            tc.verifySubstring(text('prop_shaft'), sprintf('R%g', gbd.cad.rule('shoulder_fillet')));
            tc.verifySubstring(text('housing_rear'), sprintf('%g mm', gbd.cad.rule('housing_wall')));
            tc.verifySubstring(text('carrier'), sprintf('%d pim deliği', P.parts(strcmp({P.parts.id}, 'planet')).qty));
            for s = D.sheets
                tc.verifyTrue(all(cellfun(@(t) isempty(notationLeaks(t)), s.notes)), s.partId);
                tc.verifyFalse(any(contains(s.notes, '_')));
                tc.verifyTrue(all(ismember(s.noteLines, {s.prims.text})), s.partId);
            end
        end

        function testASheetCanBeDrawn(tc)
            % outlines, dimensions and signs as elements: the picture of a sheet, with ink on it
            D = plan1('M4', struct('include', {{'ring'}}));
            file = [tempname '.png'];
            done = onCleanup(@() delete(file));
            drwPicture(D.sheets, file, 60);
            ink = mean(mean(imread(file), 3) < 200, 'all');
            tc.verifyGreaterThan(ink, 0.01);
            tc.verifyLessThan(ink, 0.3);
            mm = gbd.cad.drw.rules().mm;
            for v = D.sheets.views
                b = gbd.cad.drw.bounds(gbd.cad.drw.viewPrims(v, mm));
                tc.verifyTrue(all(b(1:2) >= v.box(1:2) - 1.5 & b(3:4) <= v.box(3:4) + 1.5), v.name);
            end
        end

        % ---- the outlines
        function testSectionOfACarrier(tc)
            % the cut through the axis and the first pin hole: hatched faces in closed form, the
            % edges of the plates and the bore, the posts in the section between the plates
            P = gbd.cad.partPlan(designCase('M1'));
            p = P.parts(strcmp({P.parts.id}, 'carrier'));
            val = @(name) p.params(strcmp({p.params.name}, name)).value;
            V = gbd.cad.drw.viewsOf(p);
            tc.verifyEqual({V.name}, {'section_A', 'end', 'section_B'});
            cut = sum(cellfun(@(q) polyarea(q(:, 1), q(:, 2)), V(1).hatch));
            % on the side of the pin hole both plates without it; on the other one a post
            t = val('plate_t');
            half = @(bore) (val('plate_d') - bore) / 2 * t;
            tc.verifyEqual(mod(val('n_pins'), 2), 1, 'this check needs an odd number of planets');
            hub = (val('hub_d_out') - val('d_hub')) * val('hub_length');
            tc.verifyEqual(cut, 2 * half(val('d_sun_bore')) + 2 * half(val('d_hub')) + hub - 2 * t * val('d_pin') ...
                + val('plate_gap') * val('post_t'), 'RelTol', 1e-6);
            post = V(3).hatch{1};
            tc.verifyEqual(numel(V(3).hatch), val('n_pins'));
            tc.verifyEqual(max(post(:, 1)) - min(post(:, 1)), val('post_w'), 'RelTol', 1e-6);
            % a point between the plates outside the posts lies in no cut face
            circles = V(2).outline(strcmp({V(2).outline.type}, 'circle') & strcmp({V(2).outline.style}, 'visible'));
            tc.verifyEqual(nnz(abs([circles.r] - val('d_pin') / 2) < 1e-6), val('n_pins'));
        end

        function testBoresBesideTheMainPlaneGetASection(tc)
            % the idlers of an M3 stand beside the plane of input and output: a section through
            % one of them, its bores called out for both
            [D, P] = plan('M3');
            for id = {'housing_rear', 'housing_front'}
                p = P.parts(strcmp({P.parts.id}, id{1}));
                s = D.sheets(strcmp({D.sheets.partId}, id{1}));
                seats = p.surfaces(strcmp({p.surfaces.type}, 'bearing_seat_housing'));
                off = vertcat(seats.center);
                seats = seats(off(:, 1) > 1e-6);
                tc.assertNotEmpty(seats, id{1});
                v = s.views(strcmp({s.views.name}, 'section_B'));
                tc.assertNumElements(v, 1, id{1});
                tc.verifyEqual({v.label_tr, v.parent}, {'B-B', 'end'});
                tc.verifyEqual(v.offset, max(off(:, 1)), 'AbsTol', 1e-9);
                e = s.views(strcmp({s.views.name}, 'end'));
                tc.verifyEqual(v.cut(:, 1), [1; 1] * e.hv(1) * v.offset, 'AbsTol', 1e-9);
                cut = @(z, y) any(cellfun(@(q) inpolygon(z, y, q(:, 1), q(:, 2)), v.hatch));
                for q = seats
                    z = (q.z0 + q.z1) / 2;
                    tc.verifyFalse(cut(z, q.center(2)), q.id);
                    tc.verifyTrue(cut(z, q.center(2) + q.d / 2 + 1), q.id);
                    d = s.dims(arrayfun(@(d) strcmp(d.kind, 'diameter') && any(strcmp(d.surfaceId, q.id)), s.dims));
                    tc.verifyNumElements(d, 1, q.id);
                    tc.verifyEqual(d.view, 'section_B');
                    tc.verifyTrue(startsWith(d.text, '2× Ø'), d.text);
                end
                % only the bores with some wall round them: nothing is drawn beyond
                y = arrayfun(@(q) q.center(2), seats);
                r = [seats.d] / 2;
                tc.verifyLessThan(v.clip(1), min(y - r) - 5);
                tc.verifyGreaterThan(v.clip(2), max(y + r) + 5);
                b = gbd.cad.drw.bounds(v.outline(strcmp({v.outline.style}, 'visible')));
                tc.verifyGreaterThanOrEqual(b(2), v.clip(1) - 1e-9);
                tc.verifyLessThanOrEqual(b(4), v.clip(2) + 1e-9);
            end
        end

        function testSectionOfATurnedPart(tc)
            P = gbd.cad.partPlan(designCase('M1'));
            for id = {'gear', 'ring', 'prop_shaft', 'planet_pin'}
                p = P.parts(strcmp({P.parts.id}, id{1}));
                V = gbd.cad.drw.viewsOf(p);
                b = gbd.cad.partBox(p);
                m = V(1).mask;
                tc.verifyEqual([min(m(:, 1)), max(m(:, 3))], b([3 6]), 'AbsTol', 1e-9, id{1});
                tc.verifyEqual(max(m(:, 4)), b(5), 'RelTol', 2e-3, id{1});
                area = polyarea(V(1).hatch{1}(:, 1), V(1).hatch{1}(:, 2));
                A = gbd.cad.profileArea(p.profile);
                if ~isempty(p.gear)                    % the teeth are not hatched
                    A = A - p.gear.b * abs(p.gear.da - p.gear.df) / 2;
                end
                tc.verifyEqual(area, abs(A), 'RelTol', 1e-3, id{1});
            end
        end
    end
end

% ---------------------------------------------------------------- the plans

function [D, P] = plan(arch)
% The sheets of a design in Turkish, laid out once in a session.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, arch)
    P = gbd.cad.partPlan(designCase(arch));
    t = tic;
    D = gbd.cad.drawingPlan(P, struct('res', designCase(arch)));
    fprintf('%s: %d sheets in %.1f s\n', arch, numel(D.sheets), toc(t));
    kept(arch) = {D, P};
end
both = kept(arch);
[D, P] = both{:};
end

function D = plan1(what, opts)
% The sheets of a design with options, or those of a list of parts.
if nargin < 2
    opts = struct();
end
if ischar(what)
    opts.res = designCase(what);
    P = gbd.cad.partPlan(opts.res);
else
    P = struct('parts', what);
end
D = gbd.cad.drawingPlan(P, opts);
end

function p = shaftOf(L)
% A hollow shaft of the length L, its diameter a sixth of it, with two bearings.
d = L / 6;
st = struct('z0', {0, L - 0.2 * d}, 'z1', {0.2 * d, L}, 'role', 'journal', 'D_brg', 1.8 * d);
p = gbd.cad.part.shaft('mid_shaft', struct('d_o', d, 'd_i', 0.6 * d, 'stations', st, 'flange', []));
[p.partNo, p.file] = deal('T-03-001');
p.instances = struct('name', 'mid_shaft_1', 'R', eye(3), 't', [0 0 0], 'explode', [0 0 0], 'phase', 0);
end

function [r, z] = corners(p)
% The radii of the cylinders of a turned part and the places of its steps, chamfers and fillets
% left out.
[r, z] = deal([]);
for e = p.profile
    if strcmp(e.type, 'line') && abs(e.p(1, 1) - e.p(2, 1)) < 1e-9 && e.p(1, 1) > 0
        r(end + 1, 1) = e.p(1, 1); %#ok<AGROW>
    elseif strcmp(e.type, 'line') && abs(e.p(1, 2) - e.p(2, 2)) < 1e-9
        z(end + 1, 1) = e.p(1, 2); %#ok<AGROW>
    end
end
end

function k = at(list, x)
[~, k] = min(abs(x(:) - list(:).'), [], 2);
end

% ---------------------------------------------------------------- what is drawn

function p = drawn(s)
% Everything on a sheet but the texts of the dimensions.
mm = gbd.cad.drw.rules().mm;
p = s.prims;
for v = s.views
    p = [p, gbd.cad.drw.viewPrims(v, mm)]; %#ok<AGROW>
end
for d = s.dims
    p = [p, gbd.cad.drw.dimPrims(d, mm)]; %#ok<AGROW>
end
end

function b = textBox(d)
% The box of the text of a dimension.
h = gbd.cad.drw.rules().mm.text_dim;
half = [gbd.cad.drw.textWidth(d.text, h), h] / 2;
if d.turned
    half = fliplr(half);
end
b = [d.textAt - half, d.textAt + half];
end

function [b, names] = signs(s)
% The boxes of the texts, frames and signs round the views.
b = zeros(0, 4);
names = {};
for d = s.dims
    b(end + 1, :) = textBox(d); %#ok<AGROW>
    names{end + 1} = [d.id ' ' d.text]; %#ok<AGROW>
end
for k = 1:numel(s.marks)
    b(end + 1, :) = s.marks(k).box; %#ok<AGROW>
    names{end + 1} = sprintf('mark %d', k); %#ok<AGROW>
end
for v = s.views
    if ~isempty(v.labelBox)
        b(end + 1, :) = v.labelBox; %#ok<AGROW>
        names{end + 1} = v.label.text; %#ok<AGROW>
    end
end
end

function [q, owner] = strokes(s)
% The lines of dimensions and leaders, rows [x1 y1 x2 y2], with the names of signs.
q = zeros(0, 4);
owner = {};
for d = s.dims
    here = [d.line(1:end - 1, :), d.line(2:end, :); d.ext];
    q = [q; here]; %#ok<AGROW>
    owner = [owner, repmat({[d.id ' ' d.text]}, 1, size(here, 1))]; %#ok<AGROW>
end
for k = 1:numel(s.marks)
    m = s.marks(k);
    here = m.ext;
    if ~isempty(m.leader)
        here = [here; m.leader(1:end - 1, :), m.leader(2:end, :)]; %#ok<AGROW>
    end
    q = [q; here]; %#ok<AGROW>
    owner = [owner, repmat({sprintf('mark %d', k)}, 1, size(here, 1))]; %#ok<AGROW>
end
end

function list = pairs(P, Q, same)
% The rows of boxes in P and Q that overlap; same: two different ones of one list.
E = 0.02;
hit = P(:, 1) < Q(:, 3).' - E & P(:, 3) > Q(:, 1).' + E & P(:, 2) < Q(:, 4).' - E & P(:, 4) > Q(:, 2).' + E;
if same
    hit = triu(hit, 1);
end
[i, j] = find(hit);
list = [i, j];
end

function yes = runsInto(q, b)
% A line through a box, looked at in steps of 0.2 mm.
n = max(2, ceil(hypot(q(3) - q(1), q(4) - q(2)) / 0.2));
t = linspace(0, 1, n).';
xy = q(1:2) + t * (q(3:4) - q(1:2));
E = 0.05;
yes = any(xy(:, 1) > b(1) + E & xy(:, 1) < b(3) - E & xy(:, 2) > b(2) + E & xy(:, 2) < b(4) - E);
end
