classdef DrwSheetTest < matlab.unittest.TestCase
    %DRWSHEETTEST The drawing plan of the parts (gbd.cad.drawingPlan): their views, dimensions,
    %   tolerance frames and signs, and the layout of their sheets.
    %
    %   The sheets of every part of every architecture are checked by what is drawn on them, in
    %   mm on the paper, without the prices of the layout. The designs are those of designCase, and
    %   with a p behind the name those with plain planet bearings (plainCase).

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4', 'M1p', 'M2p', 'M4p'}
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
                tc.verifyEqual(s.paper, struct('A3', [420 297], 'A2', [594 420], 'A1', [841 594], 'A0', [1189 841]).(s.size));
                tc.verifyEqual(s.catiaPaper, struct('A3', 5, 'A2', 4, 'A1', 3, 'A0', 2).(s.size));
            end
        end

        function testScaleFromTheSeries(tc, arch)
            D = plan(arch);
            R = gbd.cad.drw.rules();
            for s = D.sheets
                tc.verifyTrue(any(s.scale == R.scales), s.partId);
                own = strcmp({s.views.type}, 'detail');
                tc.verifyEqual([s.views(~own).scale], repmat(s.scale, 1, nnz(~own)), s.partId);
                tc.verifyTrue(all(ismember([s.views(own).scale], R.scales)) && all([s.views(own).scale] >= 4 * s.scale), s.partId);
            end
        end

        function testViewsStandInFirstAngleProjection(tc, arch)
            % the end view on the axis of the section; what is seen from the left stands on the
            % right. Every planned view is there, with its place and its cut
            [D, P] = plan(arch);
            for s = D.sheets
                p = P.parts(strcmp({P.parts.id}, s.partId));
                V = s.views;
                planned = gbd.cad.drw.viewsOf(p);
                tc.verifyEmpty(setdiff({planned(~[planned.optional]).name}, {V.name}), s.partId);
                tc.verifyEmpty(setdiff({V.name}, {planned.name}), s.partId);
                tc.verifyEqual([V.main], [true, false(1, numel(V) - 1)]);
                main = V(1);
                tc.verifyEqual(main.hv(1:3), [0 0 1]);
                for e = V(ismember({V.name}, {'end', 'back'}))
                    tc.verifyEqual(e.origin(2), main.origin(2), 'AbsTol', 1e-9, s.partId);
                    toViewer = cross(e.hv(1:3), e.hv(4:6));      % from the part to the eye
                    tc.verifyEqual(sign(e.origin(1) - main.origin(1)), -toViewer(3), 'AbsTol', 1e-12, s.partId);
                    tc.verifyEqual(main.hv(4:6), e.hv(4:6), 'AbsTol', 1e-12);
                end
                for v = V(~cellfun(@isempty, {V.parent}))
                    tc.verifyTrue(any(strcmp({V.name}, v.parent)));
                    tc.verifySize(v.cut, [2 2] * isempty(v.box2));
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
                free = strcmp({s.views.side}, 'free');
                b = vertcat(s.views(~free).box);
                both = area([min(b(:, 1:2)), max(b(:, 3:4))]);
                for v = s.views(free)
                    both = both + area(v.box);
                end
                tc.verifyLessThanOrEqual(s.fill, both / left + 1e-9, s.partId);
                tc.log(1, sprintf('%s %s %s %s: %.2f', arch, s.partId, s.size, s.scaleText, s.fill));
                aim = gbd.cad.drw.rules().mm.main_view_fill;
                if s.scale < 1 && s.fill < aim          % the search ends at a sheet that is good enough
                    last = s.tried(end);
                    tc.verifyTrue(any(strcmp(last.size, {'A1', 'A0'})) || last.clear && (last.scale >= 1 || last.fill >= aim), s.partId);
                    t = s.tried([s.tried.clear]);
                    tc.verifyTrue(all([t.fill] <= 1.25 * s.fill + 1e-9), s.partId);
                end
                % a wall of less than 2.5 mm only where no sheet has room for a larger scale
                d = s.dims(strcmp({s.dims.kind}, 'linear') & ~startsWith({s.dims.view}, 'detail'));
                if any([s.tried.clear])
                    tc.verifyGreaterThanOrEqual(max(2, min([d.nominal])) * s.scale, 2.5 - 1e-9, s.partId);
                end
            end
        end

        function testNothingOverlapsOrLeavesTheFrame(tc, arch)
            D = plan(arch);
            for s = D.sheets
                verifySheet(tc, s);
            end
        end

        function testLeadersOfSurfacesKeepClearOfDimensionLines(tc, arch)
            % a leader that ends on a dimension line would say that the frame is of the axis; an
            % axis frame ends there, in line with it. A face is met from the side, 2 mm will do.
            % The frame of a circle of holes has no leader: it hangs under their size
            [D, P] = plan(arch);
            for s = D.sheets
                S = P.parts(strcmp({P.parts.id}, s.partId)).surfaces;
                for m = s.marks(strcmp({s.marks.kind}, 'frame'))
                    if isempty(m.leader)
                        of = arrayfun(@(d) strcmp(d.kind, 'hole') && any(strcmp(d.surfaceId, m.surfaceId)), s.dims);
                        tc.verifyTrue(any(of), [s.partId ' ' m.surfaceId]);
                        continue
                    end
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

        function testLeadersKeepClearOfTheCorners(tc, arch)
            % a leader that ends at a corner, or where two seats meet, does not say which of the
            % surfaces it means: 1 mm on the paper, or a third of an edge shorter than that allows
            [D, P] = plan(arch);
            for s = D.sheets
                S = P.parts(strcmp({P.parts.id}, s.partId)).surfaces;
                axis = arrayfun(@(m) ~isempty(m.frames) && strcmp(m.frames(1).zone, 'dia'), s.marks);
                for m = s.marks(strcmp({s.marks.kind}, 'frame') & ~axis)
                    f = S(strcmp({S.id}, m.surfaceId));
                    v = s.views(strcmp({s.views.name}, m.view));
                    tip = (m.leader(end, :) - v.origin) / v.scale;
                    if isfinite(f.d) && tip(1) > f.z0 && tip(1) < f.z1
                        [ends, at] = deal([f.z0, f.z1], tip(1));
                    elseif isnan(f.d) && abs(tip(1) - f.z0) < 1e-6
                        [ends, at] = deal(edgeAt(v, f.z0, tip(2)), tip(2));
                    else                       % on a line that extends the surface
                        continue
                    end
                    if ~isempty(ends)
                        tc.verifyGreaterThan(min(abs(ends - at)) * v.scale, min(1, 0.33 * diff(ends) * v.scale) - 1e-6, ...
                            [arch ' ' s.partId ' ' m.surfaceId]);
                    end
                end
            end
        end

        function testPlanWithTheOilSystem(tc)
            % its parts have no sheet yet, and the plan says so; the sheets of the others say that
            % the oil holes are missing
            res = designCase('M4');
            P = gbd.cad.partPlan(res, struct('lube', true));
            D = gbd.cad.drawingPlan(P, struct('res', res, 'include', {{'planet_pin'}}));
            tc.verifyEqual({D.sheets.partId}, {'planet_pin'});
            tc.verifyEqual(any(startsWith({P.parts(strcmp({P.parts.id}, 'planet_pin')).features.name}, 'Oil')), ...
                any(contains(D.sheets.notes, 'yağ delikleri')));
            D = gbd.cad.drawingPlan(P, struct('res', res, 'include', {{P.parts(strcmp({P.parts.kind}, 'nozzle')).id}}));
            tc.verifyEmpty(D.sheets);
            made = P.parts(strcmp({P.parts.kind}, 'nozzle') & strcmp({P.parts.make_buy}, 'make'));
            tc.verifyEqual(numel(D.findings), double(~isempty(made)));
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
            tc.verifyEqual(P.sheets.size, 'A0');
            tc.verifyEqual({P.findings.code}, {'sheet_overflow'});
            tc.verifySubstring(P.findings.msg_tr, 'A0');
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
                if ~strcmp(s.partId, 'coupling')           % its mouth is as wide as its outside
                    tc.verifyEqual(numel(uniquetol(plain, 1e-9)), numel(plain), [s.partId ': a diameter twice']);
                end
            end
        end

        function testHousingsAndCarriersFullyDimensioned(tc, arch)
            % every face along the axis hangs together with the others by the lengths given and by
            % the wall thickness of the note, no length is there twice, and every bore, pad and
            % radius has its size
            [D, P] = plan(arch);
            for s = D.sheets
                p = P.parts(strcmp({P.parts.id}, s.partId));
                if ~any(strcmp(p.kind, {'carrier', 'housing'}))
                    continue
                end
                d = s.dims(startsWith({s.dims.view}, {'section', 'detail'}) & strcmp({s.dims.dir}, 'h') & strcmp({s.dims.kind}, 'linear'));
                d = d(~strcmp({d.view}, 'section_B') | strcmp(p.kind, 'housing'));     % that of a carrier lies across
                zz = sort(cell2mat(arrayfun(@(q) [q.a(1), q.b(1)], d(:), 'UniformOutput', false)), 2);
                tc.verifyEqual(size(uniquetol(zz, 1e-6, 'ByRows', true, 'DataScale', 1), 1), size(zz, 1), [s.partId ': a length twice']);
                nodes = uniquetol([zz(:); facesOf(p)], 1e-6, 'DataScale', 1);
                wall = p.params(strcmp({p.params.name}, 'wall'));
                [i, j] = find(triu(abs(nodes - nodes.') < 0, 1));
                if ~isempty(wall)
                    [i, j] = find(triu(abs(abs(nodes - nodes.') - wall.value) < 1e-6, 1));
                end
                parts = conncomp(graph([at(nodes, zz(:, 1)); i], [at(nodes, zz(:, 2)); j], [], numel(nodes)));
                tc.verifyEqual(max(parts), 1, sprintf('%s: no length to z = %s', s.partId, mat2str(nodes(parts ~= mode(parts)).', 6)));

                sizes = [s.dims(ismember({s.dims.kind}, {'diameter', 'hole'})).nominal];
                F = p.features(strcmp({p.features.type}, 'Pocket') & ~startsWith({p.features.name}, {'Cavity', 'Relief'}));
                for f = F(startsWith({F.name}, 'ScrewHoles'))
                    % the circle through three of the holes: places may be left out of the pattern
                    c = f.args.circles(1:3, 1:2);
                    e = c([2 3 1], :) - c;
                    r = prod(vecnorm(e, 2, 2)) / (2 * abs(det(e(1:2, :))));
                    tc.verifyTrue(any(abs(sizes - 2 * r) < 1e-6), [s.partId ': the circle of ' f.name]);
                    deep = [gbd.cad.drw.fmtValue(f.args.z1 - f.args.z0, 'tr') ' mm derindir'];
                    tc.verifyTrue(any(contains(s.notes, deep)), [s.partId ': the depth of ' f.name]);
                end
                for f = F(arrayfun(@(o) ~isempty(o.args.circles), F))      % a flat has none
                    for q = uniquetol(f.args.circles(:, 3), 1e-6, 'DataScale', 1).'
                        tc.verifyTrue(any(abs(sizes - q) < 1e-6), sprintf('%s: no diameter %.4g of %s', s.partId, q, f.name));
                    end
                end
            end
        end

        function testDowelHolesHaveTheirPlaces(tc)
            % two holes: one callout for both, and from the output axis the distance of each
            [D, P] = plan('M1');
            for id = {'housing_rear', 'housing_mid', 'housing_front'}
                s = D.sheets(strcmp({D.sheets.partId}, id{1}));
                p = P.parts(strcmp({P.parts.id}, id{1}));
                c = p.features(strcmp({p.features.name}, 'DowelHoles')).args.circles;
                own = s.dims(contains({s.dims.source}, 'DowelHoles'));
                far = abs(c(:, 1:2));
                tc.verifyEqual(sort([own.nominal]), sort(far(far > 1e-6)).', 'AbsTol', 1e-9, id{1});
                call = s.dims(contains({s.dims.source}, 'd_dowel'));
                tc.verifyEqual({call.text, call.kind}, {'2× Ø6', 'hole'}, id{1});
                tc.verifyTrue(any(contains(s.notes, 'merkezleme pimi deliği')), id{1});
            end
        end

        function testPinHasADiameterForEachSeatAndOneForItsRace(tc)
            for arch1 = {'M1', 'M1p'}
                D = plan(arch1{1});
                s = D.sheets(strcmp({D.sheets.partId}, 'planet_pin'));
                class = @(id) s.proposals.fits(strcmp({s.proposals.fits.surfaceId}, id)).class;
                on = @(id) s.dims(arrayfun(@(d) any(strcmp(d.surfaceId, id)), s.dims));
                % the datums A and B are the two seats: each has its own diameter
                for id = {'seat_a', 'seat_b'}
                    seat = on(id{1});
                    tc.verifyEqual(seat.surfaceId, id, arch1{1});
                    tc.verifyTrue(startsWith(seat.text, 'Ø') && endsWith(seat.text, [' ' class(id{1})]), seat.text);
                end
                race = on('race');
                tc.verifyTrue(startsWith(race.text, 'Ø') && endsWith(race.text, [' ' class('race')]), race.text);
                tc.verifyNotEqual(class('race'), class('seat_a'));
            end
        end

        function testSplineDatumNamesItsPitchDiameter(tc)
            D = plan('M1');
            s = D.sheets(strcmp({D.sheets.partId}, 'carrier'));
            tc.verifyEqual({s.datumSymbols(1).letter, s.datumSymbols(1).of}, {'A', 'PD'});
            tc.verifyTrue(any(strcmp({s.prims.text}, 'PD')));
            s = D.sheets(strcmp({D.sheets.partId}, 'pinion'));
            tc.verifyEqual({s.datumSymbols.of}, {'', ''});
        end

        function testTitleBlockNamesTheGrade(tc)
            % the grade of the part, not the family of its steel, and its heat treatment as a note
            [D, P] = plan('M1');
            for s = D.sheets
                p = P.parts(strcmp({P.parts.id}, s.partId));
                tc.verifyEqual(s.title.material, gbd.cad.grade(gbd.cad.partMaterial(p).grade).name, s.partId);
                tc.verifyEqual(nnz(startsWith(s.notes, 'Isıl işlem: ')), 1, s.partId);
                tc.verifyEqual(nnz(contains(s.notes, 'ISO 2768-m')), 1, s.partId);
            end
            of = @(id) D.sheets(strcmp({D.sheets.partId}, id)).title.material;
            tc.verifyEqual({of('prop_shaft'), of('gear'), of('ring'), of('housing_mid')}, ...
                {'AISI 4340', 'Pyrowear 53', '32CrMoV13', 'A357-T6'});
        end

        function testCouplingHasItsMouthAndBothSplines(tc)
            % outside and mouth have one diameter, each its own dimension; the teeth of both
            % splines with their number, module and class
            [D, P] = plan('M1');
            s = D.sheets(strcmp({D.sheets.partId}, 'coupling'));
            p = P.parts(strcmp({P.parts.id}, 'coupling'));
            val = @(name) p.params(strcmp({p.params.name}, name)).value;
            across = s.dims(strcmp({s.dims.kind}, 'diameter'));
            tc.verifyEqual(sort([across.nominal]), sort([val('d_i'), val('d_o'), val('d_o'), val('D_mouth')]), 'AbsTol', 1e-9);
            text = @(class) sprintf('Kamalı mil profili: %d diş, modül %s mm, 30°, sınıf %s (ISO 4156-1)', val('spline_z'), ...
                gbd.cad.drw.fmtValue(val('spline_m'), 'tr'), class);
            tc.verifyEqual(sort({s.callouts.text}), sort({text('5h'), text('5H')}));
            tc.verifyEqual(s.callouts(strcmp({s.callouts.text}, text('5H'))).surfaceId, 'spline_2');
            tc.verifyFalse(any(contains(s.notes, 'henüz seçilmedi')));
            tc.verifyEqual(nnz(contains(s.notes, 'bombelidir')), 1);
            % the hub of the carrier and the shaft carry the same teeth
            for id = {'carrier', 'prop_shaft'}
                q = D.sheets(strcmp({D.sheets.partId}, id{1})).callouts;
                tc.verifyTrue(any(contains({q.text}, sprintf('%d diş', val('spline_z')))), id{1});
            end
        end

        function testPropellerFlangeHasItsHoles(tc)
            [D, P] = plan('M1');
            s = D.sheets(strcmp({D.sheets.partId}, 'prop_shaft'));
            F = P.layout.prop_flange;
            tc.assertEqual(F.state, 'known');
            hole = s.dims(strcmp({s.dims.kind}, 'hole'));
            tc.verifyEqual({hole.nominal, hole.before}, {F.d_bolt, sprintf('%d× Ø', F.n)}, 'AbsTol', 1e-9);
            tc.verifyTrue(any(abs([s.dims.nominal] - F.circle) < 1e-9));
            e = s.views(strcmp({s.views.name}, 'end')).outline;
            e = e(strcmp({e.type}, 'circle'));
            tc.verifyEqual(nnz(abs([e.r] - F.d_bolt / 2) < 1e-9), F.n);
            % the hole in the plane of the section is no cut face
            v = s.views(1);
            q = P.parts(strcmp({P.parts.id}, 'prop_shaft')).surfaces;
            z = q(strcmp({q.id}, 'flange')).z0 - 1;
            in = cellfun(@(q) inpolygon(z, F.circle / 2, q(:, 1), q(:, 2)), v.hatch);
            tc.verifyFalse(any(in));
            tc.verifyTrue(any(cellfun(@(q) inpolygon(z, F.circle / 2 + F.d_bolt, q(:, 1), q(:, 2)), v.hatch)));
        end

        function testNoLeaderRunsAcrossACarrier(tc, arch)
            % the scale leaves the signs of the plates room beside them: a leader does not go
            % through one plate to the other, and is on the part for 10 mm of the paper at most
            [D, P] = plan(arch);
            for id = {P.parts(strcmp({P.parts.kind}, 'carrier')).id}
                s = D.sheets(strcmp({D.sheets.partId}, id{1}));
                for m = s.marks(~arrayfun(@(q) isequal(q.inner, true) || isempty(q.leader), s.marks))
                    v = s.views(strcmp({s.views.name}, m.view));
                    b = v.mask * v.scale + v.origin([1 2 1 2]);
                    on = [];
                    for k = 1:size(m.leader, 1) - 1        % points 0.1 mm apart
                        t = (0:0.1:norm(diff(m.leader(k:k + 1, :)))).' / norm(diff(m.leader(k:k + 1, :)));
                        q = m.leader(k, :) + t * diff(m.leader(k:k + 1, :));
                        on = [on; any(q(:, 1) >= b(:, 1).' & q(:, 1) <= b(:, 3).' & q(:, 2) > b(:, 2).' & q(:, 2) < b(:, 4).', 2)]; %#ok<AGROW>
                    end
                    name = sprintf('%s %s: %s', arch, id{1}, m.surfaceId);
                    tc.verifyLessThan(0.1 * nnz(on), 10.5, name);
                    last = find(~on, 1, 'last');           % what is on the part before that comes out again
                    tc.verifyLessThan(0.1 * nnz(on(1:last)), 1.5, name);
                end
            end
        end

        function testFlangePatternOfTheAppHasBoltsAndDowels(tc)
            % a torque that no published pattern holds: the holes of bolts and dowels have a
            % callout each, and the note tells them apart
            res = designCase('M2');
            P = gbd.cad.partPlan(res);
            F = P.layout.prop_flange;
            tc.assertEqual(F.state, 'own');
            s = gbd.cad.drawingPlan(P, struct('res', res, 'include', {{'prop_shaft'}})).sheets;
            hole = s.dims(strcmp({s.dims.kind}, 'hole'));
            tc.verifyEqual(sort({hole.before}), sort({sprintf('%d× Ø', F.n), sprintf('%d× Ø', F.dowels)}));
            tc.verifyEqual(sort([hole.nominal]), sort([F.d_bolt, F.d_dowel]), 'AbsTol', 1e-9);
            % one line leads to the hole of a bolt, the other to that of a dowel
            v = s.views(strcmp({s.views.name}, 'end'));
            tip = (vertcat(hole.tips) - v.origin) / s.scale .* [v.hv(1), 1];
            leads = @(q) any(abs(hypot(tip(:, 1) - q(:, 1).', tip(:, 2) - q(:, 2).') - q(1, 3) / 2) < 1e-6, 2);
            tc.verifyEqual(sort([leads(F.holes), leads(F.dowel_holes)] * [1; 2]), [1; 2], 'a callout for each kind');
            tc.verifyEqual(nnz(contains(s.notes, 'uygulama boyutlandırdı')), 1);
            tc.verifyFalse(any(contains(s.notes, 'pervanesinin cıvata düzenine')));
            verifySheet(tc, s);
        end

        function testFramesOfHolesHangUnderTheirCallout(tc, arch)
            % the frame of a pattern of holes belongs to the text that counts them, the places
            % of the holes are basic, and one frame holds the whole pattern (CZ)
            D = plan(arch);
            found = 0;
            for s = D.sheets
                for f = s.frames(contains({s.frames.key}, {'/bolt_holes/', '/dowel_holes/'}))
                    what = [arch ' ' f.key];
                    id = extractBetween(f.key, '/', '/');
                    d = s.dims(strcmp({s.dims.kind}, 'hole') & arrayfun(@(d) any(strcmp(d.surfaceId, id{1})), s.dims));
                    tc.assertNumElements(d, 1, what);
                    tc.verifyEqual({f.pattern, f.characteristic, f.view}, {'CZ', 'position', d.view}, what);
                    tc.verifyEmpty(f.leader, what);
                    m = s.marks(arrayfun(@(m) any(strcmp({m.frames.key}, f.key)), s.marks));
                    gap = d.line(1, 2) - m.box(4);
                    tc.verifyTrue(gap > 0 && gap < 2, what);
                    ends = sort(d.line(1:2, 1));
                    tc.verifyTrue(m.box(3) > ends(1) && m.box(1) < ends(2), what);
                    found = found + 1;
                end
                circle = s.dims(contains({s.dims.source}, 'flange_circle_d'));
                tc.verifyTrue(all([circle.basic]), [arch ' ' s.partId]);
            end
            tc.verifyGreaterThan(found, 1, arch);
        end

        function testRingGearAndItsSeatShareThePinGrooves(tc)
            % the same number and diameter on both sheets; the groove of the snap ring enlarged
            [D, P] = plan('M1');
            call = @(id) D.sheets(strcmp({D.sheets.partId}, id)).dims;
            [a, b] = deal(call('ring'), call('housing_front'));
            a = a(contains({a.source}, 'pin_groove_d'));
            b1 = b(contains({b.source}, 'ring_pins_d'));
            tc.verifyEqual(a.text, b1.text);
            s = D.sheets(strcmp({D.sheets.partId}, 'housing_front'));
            v = s.views(strcmp({s.views.type}, 'detail'));
            tc.assertNumElements(v, 1);
            tc.verifyGreaterThanOrEqual(v.scale, 4 * s.scale);
            tc.verifyEqual(v.label.text, sprintf('Z (%g:1)', v.scale));
            g = b(contains({b.source}, 'ring_groove_w'));
            p = P.parts(strcmp({P.parts.id}, 'housing_front'));
            tc.verifyEqual({g.view, g.nominal}, {v.name, p.params(strcmp({p.params.name}, 'ring_groove_w')).value}, 'AbsTol', 1e-9);
            r = s.views(1).zooms(strcmp({s.views(1).zooms.type}, 'circle'));
            tc.verifyNumElements(r, 1);
        end

        function testEdgesOfTheEndViewsMeet(tc, arch)
            % an edge that stops ends on another one: there are no gaps in an outline
            [~, P] = plan(arch);
            for p = P.parts(strcmp({P.parts.make_buy}, 'make'))
                V = gbd.cad.drw.viewsOf(p);
                for v = V(ismember({V.name}, {'end', 'back'}) | strcmp({V.parent}, 'section_A') & strcmp({V.type}, 'section'))
                    e = v.outline(strcmp({v.outline.style}, 'visible'));
                    open = find(ismember({e.type}, {'line', 'arc'}));
                    for k = open
                        for q = endsOf(e(k)).'
                            near = arrayfun(@(o) gapTo(o, q.'), e([1:k - 1, k + 1:end]));
                            tc.verifyLessThan(min([near, Inf]), 0.01, sprintf('%s %s, %s: %s', arch, p.id, v.name, mat2str(q.', 5)));
                        end
                    end
                end
            end
        end

        function testRibsOfANose(tc, arch)
            % the sheet of a housing half with ribs shows the side they stand on, with both edges
            % of each; one in the plane of the section has its free edge there and no hatching;
            % the note counts them
            [D, P] = plan(arch);
            ribbed = P.parts(arrayfun(@(p) any(startsWith({p.features.name}, 'Rib_')), P.parts));
            tc.assertNotEmpty(ribbed);
            for p = ribbed
                s = D.sheets(strcmp({D.sheets.partId}, p.id));
                A = [p.features(startsWith({p.features.name}, 'Rib_')).args];
                v = s.views(strcmp({s.views.name}, 'back'));
                tc.assertNumElements(v, 1, [arch ' ' p.id]);
                e = v.outline(strcmp({v.outline.type}, 'line') & strcmp({v.outline.style}, 'visible'));
                for a = A
                    u = [cosd(a.angle) * v.hv(1), sind(a.angle)];
                    for off = [-1 1] * a.t / 2
                        beside = arrayfun(@(k) all(abs(k.p * [-u(2); u(1)] - off) < 1e-6) && all(k.p * u.' > 0), e);
                        tc.verifyTrue(any(beside), sprintf('%s %s: rib at %g°', arch, p.id, a.angle));
                    end
                end
                v = s.views(1);
                e = v.outline(strcmp({v.outline.type}, 'line'));
                for a = A(abs(cosd([A.angle])) < 1e-9)
                    up = sind(a.angle);
                    q = [a.z(:), up * a.r([2 3]).'];
                    tc.verifyTrue(any(arrayfun(@(k) max(abs(k.p - q), [], 'all') < 1e-6, e)), [arch ' ' p.id]);
                    in = [mean(a.z), up * (a.r(3) + (a.r(2) - a.r(3)) / 4)];
                    tc.verifyFalse(any(cellfun(@(h) inpolygon(in(1), in(2), h(:, 1), h(:, 2)), v.hatch)), [arch ' ' p.id]);
                    tc.verifyTrue(any(v.mask(:, 1) <= in(1) & v.mask(:, 3) >= in(1) & v.mask(:, 2) <= in(2) & v.mask(:, 4) >= in(2)));
                end
                note = s.notes(contains(s.notes, 'kaburga bağlar'));
                tc.verifyNumElements(note, 1, [arch ' ' p.id]);
                tc.verifySubstring(note{1}, sprintf('Burnu duvara %d kaburga', numel(A)));
            end
        end

        function testCrownOfAPlanetStandsInItsGearData(tc)
            % 11 µm of the housing analysis; without one there is no row
            res = designCase('M1');
            for um = {[], 11}
                P = gbd.cad.partPlan(res, struct('crown', um{1}));
                G = gbd.cad.drawingPlan(P, struct('res', res, 'include', {{'planet'}})).sheets.gearTable;
                row = G(strcmp({G.label_tr}, 'Diş boyunca bombe'));
                tc.verifyNumElements(row, numel(um{1}));
            end
            tc.verifyEqual(row.value, '0,011 mm');
        end

        function testPinGroovesOpenTheSeatInTheEndView(tc)
            % the edge of the seat and those of the grooves meet without a gap, however narrow a
            % groove is; the section leaves them out and the note says so
            for arch = {'M1', 'M2', 'M4'}
                P = gbd.cad.partPlan(designCase(arch{1}));
                for p = P.parts(arrayfun(@(q) any(strcmp({q.features.name}, 'RingLip')), P.parts))
                    V = gbd.cad.drw.viewsOf(p);
                    c = p.features(strcmp({p.features.name}, 'PinGrooves')).args.circles;
                    R = p.features(strcmp({p.features.name}, 'RingEntry')).args.circles(3) / 2;
                    n = size(c, 1);
                    e = V(strcmp({V.name}, 'end')).outline;
                    e = e(strcmp({e.type}, 'arc'));
                    seat = e(abs([e.r] - R) < 1e-6);
                    tc.verifyNumElements(seat, n, [arch{1} ' ' p.id]);
                    tc.verifyNumElements(e(abs([e.r] - c(1, 3) / 2) < 1e-6), n, [arch{1} ' ' p.id]);
                    half = acosd(1 - c(1, 3)^2 / (8 * R^2));
                    tc.verifyEqual(sum([seat.a1] - [seat.a0]), 360 - 2 * n * half, 'AbsTol', 1e-6, [arch{1} ' ' p.id]);
                    groove = p.features(strcmp({p.features.name}, 'RingGroove')).args;
                    q = V(1).outline(strcmp({V(1).outline.type}, 'line'));
                    x = arrayfun(@(k) all(abs(k.p(:, 1) - groove.z0) < 1e-6), q);
                    tc.verifyTrue(any(arrayfun(@(k) abs(diff(k.p(:, 2))) > 2 * R - 1e-6, q(x))), [arch{1} ' ' p.id]);
                end
            end
            s = plan('M1').sheets;
            s = s(strcmp({s.partId}, 'housing_front'));
            tc.verifyTrue(any(contains(s.notes, 'Kesitte gösterilmez')));
        end

        function testHousingShowsBothSidesWhereThereIsRoom(tc)
            % the second view from an end never makes the sheet larger
            D = plan('M0');
            s = D.sheets(strcmp({D.sheets.partId}, 'housing_rear'));
            tc.verifyTrue(any(strcmp({s.views.name}, 'back')));
            v = s.views(ismember({s.views.name}, {'end', 'back'}));
            tc.verifyEqual(v(1).hv(1:3), -v(2).hv(1:3));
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
                    digits = 2 + (d.basic || ~isempty(regexp(d.after, '^ ?[A-Za-z]{1,2}[1-4]\>', 'once')));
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
                % a seat whose sister on the other side of the main plane is a datum is a note
                here = regexp([{s.frames.key}, s.frames.also], '(?<=/)[^/]+(?=/)', 'match', 'once');
                noted = setdiff({T.frames.surfaceId}, here);
                tc.verifyEqual(nnz(contains(s.notes, 'A-A düzleminin diğer yanındaki')), numel(noted), s.partId);
                of = @(x) x(~ismember({x.surfaceId}, noted));
                tc.verifyEqual(sort([{s.frames.key}, s.frames.also]), sort({of(T.frames).key}), s.partId);
                tc.verifyEqual(sort([{s.surfaceSymbols.key}, s.surfaceSymbols.also]), sort({of(T.surfaces).key}), s.partId);
                tc.verifyEqual({s.datumSymbols.letter}, {T.datums.letter}, s.partId);
                for f = T.fits(ismember({T.fits.surfaceId}, noted))
                    tc.verifyTrue(any(contains(s.notes, [': ' f.class ','])), f.key);
                end
                for f = of(T.fits)
                    on = arrayfun(@(d) ismember(d.kind, {'diameter', 'hole'}) && any(strcmp(d.surfaceId, f.surfaceId)) ...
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
            tc.verifyEqual({of('z'), of('mn'), of('beta'), of('x')}, {'90', '2 mm', '15° sol', '0'});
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
                    n = regexp(q.label_en, '^Span over (\d+) teeth, no backlash$', 'tokens', 'once');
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
            tc.verifyTrue(d.basic);
            box = gbd.cad.drw.dimPrims(d, gbd.cad.drw.rules().mm);
            box = vertcat(box(end - 3:end).p);                   % the four lines round it
            w = gbd.cad.drw.textWidth(d.text, gbd.cad.drw.rules().mm.text_dim);
            tc.verifyEqual([min(box); max(box)], d.textAt + [-1; 1] .* (max(box) - min(box)) / 2, 'AbsTol', 1e-9);
            tc.verifyGreaterThan(max(max(box) - min(box)), w);
            tc.verifyTrue(any(startsWith({s.dims.text}, sprintf('%d× Ø', designCase('M1').R.best.t.N))));
            % without the frame the size is an ordinary one
            keys = {s.proposals.frames(strcmp({s.proposals.frames.characteristic}, 'position')).key};
            off = struct('key', keys, 'remove', true);
            D = plan1('M1', struct('include', {{'carrier'}}, 'overrides', off));
            tc.verifyFalse(any(strcmp({D.sheets.frames.characteristic}, 'position')));
            tc.verifyFalse(any([D.sheets.dims.basic]));
        end

        function testPinHolesAreOnePattern(tc, arch)
            % ISO 1101:2017, 8.2.2.1.2: without CZ the zones of several holes are independent,
            % and the axis and the plate of the carrier leave the turn about the axis open
            for s = plan(arch).sheets
                for f = s.frames(strcmp({s.frames.characteristic}, 'position'))
                    several = ~isempty(f.also);
                    if several && numel(f.datumRefs) < 3
                        tc.verifyEqual(f.pattern, 'CZ', [s.id ' ' f.key]);
                    end
                    tc.verifyEqual(contains(f.cells{2}, ' CZ'), strcmp(f.pattern, 'CZ'), [s.id ' ' f.key]);
                end
                if startsWith(s.partId, 'carrier')
                    f = s.frames(startsWith({s.frames.key}, [s.partId '/pin_bore_']));
                    at = strcmp({f.characteristic}, 'position');
                    tc.verifyEqual({f(at).pattern, f(~at).pattern}, {'CZ', ''}, s.id);
                    tc.verifyNotEmpty(f(at).also, s.id);
                    tc.verifyTrue(any(strcmp({s.prims.text}, 'CZ')), s.id);
                end
            end
        end

        function testOneHoleOfItsOwn(tc)
            % the user gives the third pin hole another class: the others share the callout, the
            % third is a note
            D = plan1('M1', struct('include', {{'carrier'}}, 'overrides', struct('key', 'carrier/pin_bore_3/fit', 'class', 'H7')));
            tc.verifyEqual(nnz(startsWith({D.sheets.dims.text}, sprintf('%d× Ø', designCase('M1').R.best.t.N - 1))), 1);
            note = D.sheets.notes(contains(D.sheets.notes, 'pim deliği 3'));
            tc.assertNumElements(note, 1);
            tc.verifySubstring(note{1}, 'H7, ');
            tc.verifySubstring(note{1}, ' CZ A B');
            tc.verifyTrue(any(strcmp(D.sheets.notes, gbd.ui.str('drwsheet_note_pattern', 'tr'))));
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
            tc.verifySubstring(text('prop_shaft'), sprintf('yarıçapı %g mm', gbd.cad.rule('shoulder_fillet')));
            tc.verifySubstring(text('gear'), sprintf('Deliğin iki ucundaki pahlar %g × 45°', gbd.cad.rule('shoulder_fillet')));
            tc.verifySubstring(text('housing_rear'), sprintf('%g mm', gbd.cad.rule('housing_wall')));
            tc.verifySubstring(text('carrier'), sprintf('%d pim deliği', P.parts(strcmp({P.parts.id}, 'planet')).qty));
            % parts that turn as a whole carry the balance grade, the others do not; the envelope
            % requirement is said where the views show diameters with a class
            for id = {'prop_shaft', 'carrier', 'pinion'}
                tc.verifySubstring(text(id{1}), 'ISO 21940-11, G 6,3', id{1});
            end
            tc.verifyFalse(contains(text('planet'), 'ISO 21940-11'));
            tc.verifyFalse(contains(text('housing_rear'), 'ISO 21940-11'));
            tc.verifySubstring(text('prop_shaft'), 'zarf koşulu');
            for s = D.sheets
                tc.verifyTrue(all(cellfun(@(t) isempty(notationLeaks(t)), s.notes)), s.partId);
                tc.verifyFalse(any(contains(s.notes, '_')));
                tc.verifyTrue(all(ismember(s.noteLines, {s.prims.text})), s.partId);
            end
        end

        function testCarrierSheetNamesItsFilletsAndItsCoating(tc)
            [~, P] = plan('M1');
            k = find(strcmp({P.parts.kind}, 'carrier'), 1);
            r = P.parts(k).params(strcmp({P.parts(k).params.name}, 'post_fillet')).value;
            fillet = sprintf(gbd.ui.str('drwsheet_note_post_fillet', 'tr'), gbd.cad.drw.fmtValue(r, 'tr'));
            coat = gbd.ui.str('drwsheet_note_pin_coat', 'tr');
            for id = {'4340', 'TI64'}
                P.parts(k).grade = id{1};
                D = gbd.cad.drawingPlan(P, struct('lang', 'tr'));
                notes = D.sheets(strcmp({D.sheets.partId}, P.parts(k).id)).notes;
                tc.verifyEqual([nnz(strcmp(notes, fillet)), nnz(strcmp(notes, coat))], [1, strcmp(id{1}, 'TI64')], id{1});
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
            % edges of the plates and the bore, the posts in the section between the plates. The
            % cut meets a post only with an odd number of planets, and the end view shows whole
            % circles only where the hub leaves the pin holes free: the study with five planets
            % and the full torque for the whole life (pin circle 180 mm, pin hole 45 mm, hub 120 mm)
            S = studyRegistry();
            S.set('planet_counts', 5);
            S.set('mission_mode', 'continuous');
            P = gbd.cad.partPlan(gbd.run(S.toStruct()));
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
                    if ~startsWith(d.text, '2× Ø')              % its sister is no datum: a note for that one
                        tc.verifyEqual(nnz(contains(s.notes, 'A-A düzleminin diğer yanındaki')), 1, id{1});
                    end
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
                area = sum(cellfun(@(q) polyarea(q(:, 1), q(:, 2)), V(1).hatch)) / 2;
                A = gbd.cad.profileArea(p.profile);
                F = p.features(strcmp({p.features.name}, 'PropellerHoles'));
                if ~isempty(F)                         % one of its holes lies above, one below the axis
                    A = abs(A) - F.args.circles(1, 3) * (F.args.z1 - F.args.z0);
                end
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
% The sheets of the parts of a design in Turkish, laid out once in a session; that of the
% whole gearbox is for DrwAssemblyTest.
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
    t = tic;
    D = gbd.cad.drawingPlan(P, struct('res', res, 'include', {{P.parts.id}}));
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

function y = edgeAt(v, z, at)
% The ends of the edge at z of the cut face of a view that holds the height at, [] for none.
y = [];
for q = v.hatch
    next = circshift(q{1}, -1);
    for i = find(abs(q{1}(:, 1) - z) < 1e-6 & abs(next(:, 1) - z) < 1e-6).'
        e = sort([q{1}(i, 2), next(i, 2)]);
        if at > e(1) && at < e(2)
            y = e;
        end
    end
end
end

function z = facesOf(p)
% The faces of a housing or carrier across its axis; the bosses of a plate end where its seats do.
z = [];
for f = p.features(ismember({p.features.type}, {'Pad', 'Pocket'}))
    if ~startsWith(f.name, {'Post', 'Relief', 'ScrewHoles'})     % their depth is a note
        z = [z; f.args.z0; f.args.z1]; %#ok<AGROW>
    end
end
if strcmp(p.kind, 'carrier')
    z = zeros(0, 1);
    for f = p.features(strcmp({p.features.type}, 'Shaft'))
        q = cat(3, f.args.profile.p);
        z = [z; reshape(q(:, 2, :), [], 1)]; %#ok<AGROW>
    end
end
end

function k = at(list, x)
[~, k] = min(abs(x(:) - list(:).'), [], 2);
end

function q = endsOf(e)
% The two ends of a line or an arc, one a row.
q = e.p;
if strcmp(e.type, 'arc')
    q = e.p + e.r * [cosd([e.a0; e.a1]), sind([e.a0; e.a1])];
end
end

function d = gapTo(e, q)
% How far the point q is from a line, an arc or a circle.
switch e.type
    case 'line'
        v = e.p(2, :) - e.p(1, :);
        t = max(0, min(1, (q - e.p(1, :)) * v.' / (v * v.')));
        d = norm(e.p(1, :) + t * v - q);
    case 'circle'
        d = abs(norm(q - e.p) - e.r);
    otherwise
        w = q - e.p;
        d = min(vecnorm(endsOf(e) - q, 2, 2));
        if mod(atan2d(w(2), w(1)) - e.a0, 360) <= e.a1 - e.a0
            d = min(d, abs(norm(w) - e.r));
        end
end
end
