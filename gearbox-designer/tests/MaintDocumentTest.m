classdef MaintDocumentTest < matlab.unittest.TestCase
    %MAINTDOCUMENTTEST The maintenance plan of a design, the handbook made of it and its
    %   workbook: every part has its job, every job its reason, what is not known stands first,
    %   and both files hold what the plan holds.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4', 'P2'}
    end

    methods (Test)
        % ---- the plan
        function testEveryBearingAndGearHasItsTask(tc, arch)
            M = maintPlanCase(arch);
            tc.assertTrue(M.ok);
            keys = {};
            for j = M.jobs
                keys = [keys, {j.parts.key}]; %#ok<AGROW>
            end
            tc.verifyEmpty(setdiff({M.life.items.key}, keys), 'a bearing without a job');
            A = gbd.arch.parts(resultOf(arch));
            tc.verifyEmpty(setdiff({A.shafts.key}, keys), 'a shaft without a job');
            teeth = M.wear(strcmp({M.wear.kind}, 'tooth'));
            tc.verifyEmpty(setdiff(erase({teeth.id}, 'tooth_'), keys), 'a gear without a job');
            tc.verifyEqual([M.jobs.no], 1:numel(M.jobs));
        end

        function testEveryTaskSaysWhy(tc, arch)
            M = maintPlanCase(arch);
            for j = M.jobs
                for f = {'title', 'what', 'why', 'found'}
                    tc.verifyNotEmpty(j.([f{1} '_tr']), [j.id ' ' f{1}]);
                    tc.verifyNotEmpty(j.([f{1} '_en']), [j.id ' ' f{1}]);
                end
                tc.verifyNotEmpty(j.interval.reason_tr, j.id);
                tc.verifyNotEmpty(j.tools, j.id);
                % a number of hours only with a source or a calculation behind it
                if ~isnan(j.interval.value)
                    tc.verifyTrue(ismember(j.interval.basis, {'computed', 'published', 'input'}), j.id);
                    tc.verifyNotEmpty(j.interval.source_tr, j.id);
                end
            end
            o = M.jobs(strcmp({M.jobs.id}, 'overhaul'));
            bolts = M.torques(strcmp({M.torques.id}, 'joint_bolt')).count;
            halves = nnz(strcmp({M.P.parts.kind}, 'housing'));
            % 30 prepare, 20 drain, 20 rig, 15 a lift, 2 a bolt, 15 fill, 15 second look, 30 run
            tc.verifyEqual(o.minutes, 130 + 15 * halves + 2 * bolts, 'the time to open and close the box');
        end

        function testWhyTheBoxIsOpenedSoEarly(tc)
            % fourteen alike roller bearings of 12,000 h at 93 %, by hand
            L = gbd.maint.life('set', 12000, 'roller', 14);
            L.items.label_tr = 'Rulman';
            L.items.label_en = 'Bearing';
            X = gbd.maint.explain(L, 93);
            q = log(1 / 0.93) / log(1 / 0.9);
            tc.verifyEqual(X.period_h, 12000 * (q / 14)^(8 / 9), 'RelTol', 1e-9);
            tc.verifyEqual(X.one_h, 12000 * q^(8 / 9), 'RelTol', 1e-9);
            tc.verifyEqual(X.one_pct, 100 * 0.93^(1 / 14), 'RelTol', 1e-9);
            tc.verifyEqual(X.need.L10_h, [4000; 7000] * (14 / q)^(8 / 9), 'RelTol', 1e-9);
            % and back: that life gives the period asked for
            back = gbd.maint.life('period', gbd.maint.life('set', X.need.L10_h(1), 'roller', 14), 0.93);
            tc.verifyEqual(back, 4000, 'RelTol', 1e-9);
            tc.verifyEqual(X.top_pct, 100, 'RelTol', 1e-9);
            text = strjoin(X.text_en, ' ');
            for word = {'14 bearings', '12,000 hours', '99.4 %', '93 %', 'chain', '4,000 hours', '5,627 hours'}
                tc.verifySubstring(text, word{1});
            end
            X = gbd.maint.explain(gbd.maint.life([]), 93);
            tc.verifyEqual({X.n, X.period_h, numel(X.text_tr)}, {0, NaN, 1});
        end

        function testStudyPeriodAndItsWords(tc)
            M = maintPlanCase('M1');
            tc.verifyEqual(M.period.value, 10 * floor(M.why.period_h / 10));
            tc.verifyLessThan(M.period.value, M.why.one_h / 2, 'far below what one bearing would reach');
            tc.verifySubstring(strjoin(M.why.text_tr, ' '), [gbd.ui.fmt(M.period.value, 'tr') ' saat']);
            tc.verifyEqual(M.pct, 93);
            % another percentage: the period follows, the jobs of the workshop with it
            res = designCase('M1');
            N = gbd.maint.plan(res, M.P, [], struct('reliability_pct', 99, 'temps', struct([])));
            tc.verifyLessThan(N.period.value, M.period.value);
            shop = N.jobs(strcmp({N.jobs.id}, 'bearings'));
            tc.verifyEqual(shop.interval.value, N.period.value);
            % outside the range there is no period; the open points begin with it
            N = gbd.maint.plan(res, M.P, [], struct('reliability_pct', 85, 'temps', struct([])));
            tc.verifyEqual(N.period.value, NaN);
            tc.verifyEqual(N.unknowns(1).id, 'period');
            B = gbd.maint.document(N);
            tc.verifySubstring(B.lead{1}.text_en, 'not known');
        end

        function testOwnValuesOfTheUser(tc)
            M = maintPlanCase('M1');
            id = M.wear(strcmp({M.wear.basis}, 'none')).id;
            ctx = struct('own', struct('oil_change', 300), 'limits', struct(id, 0.05), 'temps', struct([]));
            N = gbd.maint.plan(designCase('M1'), M.P, [], ctx);
            j = N.jobs(strcmp({N.jobs.id}, 'oil_change'));
            tc.verifyEqual({j.interval.value, j.interval.basis}, {300, 'input'});
            tc.verifyEqual(N.wear(strcmp({N.wear.id}, id)).limit, 0.05);
            u = N.unknowns(strcmp({N.unknowns.id}, 'intervals'));
            tc.verifyFalse(contains(u.text_en, 'Oil change'));
        end

        function testLubricationPartsAreServiced(tc, arch)
            M = maintPlanCase(arch);
            res = resultOf(arch);
            Y = gbd.cad.oil.system(M.P, gbd.cad.oil.supply(res));
            tc.verifyEmpty(setdiff({Y.equipment.kind}, {M.points.id}), 'a part of the oil system nobody serves');
            ids = gbd.maint.data('tasks').id;
            for p = M.points
                tc.verifyNotEmpty(p.jobs, p.id);
                tc.verifyTrue(all(ismember(p.jobs, ids)), p.id);
                tc.verifyEqual(p.count == 0, strcmp(p.where_en, gbd.ui.str('maintdoc_where_none', 'en')), p.id);
            end
        end

        function testOrderTakesEveryPartOffOnce(tc, arch)
            M = maintPlanCase(arch);
            tc.verifyEqual(M.order(1).id, 'joint');
            off = [M.order.parts];
            own = M.P.parts([M.P.parts.group] ~= 5);
            % the shafts come out of the box and are stripped; every other part once
            parts = setdiff({own.id}, {'housing_rear'});
            tc.verifyEmpty(setdiff(parts, off), 'a part that never comes off');
            tc.verifyEqual(numel(off), numel(unique(off)), 'a part that comes off twice');
            % nothing comes off before what sits on it can: a part after the one that carries it
            % has left the box
            seats = M.P.layout.seats;
            for s = seats(startsWith({seats.on}, 'housing_') & ~startsWith({seats.part}, 'housing_'))
                lift = find(cellfun(@(p) any(strcmp(p, s.on)), {M.order.parts}), 1);
                out = find(cellfun(@(p) any(strcmp(p, s.part)), {M.order.parts}), 1);
                if ~isempty(lift)
                    tc.verifyGreaterThan(out, lift, s.part);
                end
            end
        end

        function testShaftLosesFirstWhatWasPutOnLast(tc)
            % M3: the bearing at the outer end of the liner comes off at the rear, what stands before
            % the teeth at the front, both before the intermediate shaft can leave the housing; what
            % is left comes off on the bench. The propeller shaft leaves to the front, past nothing.
            M = maintPlanCase('M3');
            id = {M.order.id};
            of = @(x) find(strcmp(id, x));
            name = @(x) regexprep(M.P.parts(strcmp({M.P.parts.id}, x)).name_en, '\s*\([^()]*\)$', '');
            out = of('out_idler_pinion');
            tc.verifyLessThan([of('off_idler_pinion_front'), of('off_idler_pinion_rear')], out);
            s = M.order(of('off_idler_pinion_front'));
            tc.verifySubstring(s.apart_en, sprintf('at the front end, in this order: %s, %s.', name('brg_idler_roller'), ...
                name('spacer_idler_pinion_c')));
            s = M.order(of('off_idler_pinion_rear'));
            tc.verifyEqual(s.parts, {'brg_idler_qj'});
            tc.verifySubstring(M.order(out).apart_en, 'to the front');
            s = M.order(of('strip_idler_pinion'));
            tc.verifyEqual(s.parts, {'spacer_idler', 'brg_idler_roller', 'spacer_idler_pinion_a', 'idler_gear', ...
                'spacer_idler_pinion_b'});
            tc.verifySubstring(s.together_en, sprintf('from the rear end, in this order: %s, %s, ', ...
                name('spacer_idler_pinion_b'), name('idler_gear')));
            out = of('out_prop_shaft');
            tc.verifySubstring(M.order(out).apart_en, 'to the front');
            off = of('off_prop_shaft_rear');
            tc.verifyLessThan(off, out);
            tc.verifyLessThan(off(1), of('lift_housing_front'));         % the bearing in the rear housing
            tc.verifySubstring(M.order(off(1)).apart_en, name('brg_prop_roller'));
            tc.verifyEmpty(M.order(off(1)).parts);                       % its twin in the liner is still in
            tc.verifyEqual(M.order(off(2)).parts, {'spacer_prop_a', 'gear', 'spacer_prop_b'});
        end

        function testRingComesOffBeforeItsLiner(tc, arch)
            % and a liner that went in with its bearings comes out with them, when the shaft has left
            M = maintPlanCase(arch);
            L = M.P.layout.liners;
            stepOf = @(x) find(cellfun(@(p) any(strcmp(p, x)), {M.order.parts}));
            for q = reshape(L(~cellfun(@isempty, {L.ring})), 1, [])
                tc.verifyLessThan(stepOf(q.ring), stepOf(q.part), q.part);
                qj = q.inside{contains(q.inside, '_qj')};
                if q.closed
                    tc.verifyEqual(stepOf(qj), stepOf(q.part), q.part);
                else
                    tc.verifyLessThan(stepOf(q.ring), stepOf(qj), q.part);
                    tc.verifyLessThan(stepOf(qj), stepOf(q.part), q.part);
                end
            end
        end

        function testUnknownsOfThePlan(tc)
            M = maintPlanCase('M1');
            ids = {M.unknowns.id};
            tc.verifyTrue(all(ismember({'intervals', 'stop', 'dry', 'torques', 'lube'}, ids)));
            tc.verifyEqual(ismember('bearings', ids), M.life.n_required > 0);
            tc.verifyFalse(ismember('duty', ids), 'the study has its own duty');
            % what is worked out leaves the list
            res = designCase('M1');
            S = gbd.calc.lube.spec();
            in = cell2struct({S.inputs.default}, {S.inputs.id}, 2);
            in.lube_heat = gbd.calc.lube.designSets(res).values.lube_heat;
            stop = struct('id', 'stop_torque', 'value', 9000, 'limit', 12000, 'state', 'pass', 'reason_tr', '', 'reason_en', '');
            N = gbd.maint.plan(res, M.P, [], struct('lube', in, 'torsion', struct('checks', stop), 'temps', struct([])));
            tc.verifyFalse(any(ismember({'lube', 'stop'}, {N.unknowns.id})));
            res.params.mission_mode = 'continuous';
            N = gbd.maint.plan(res, M.P, [], struct('temps', struct([])));
            tc.verifyTrue(ismember('duty', {N.unknowns.id}));
        end

        % ---- the handbook
        function testDocumentIsWhole(tc, arch)
            % every block can be written in both languages
            B = gbd.maint.document(maintPlanCase(arch));
            holder = gbd.report.doc.new('whole', {'a', 'b'});
            holder = gbd.report.doc.add(holder, 'purpose', [B.lead, B.sections.blocks]);
            gbd.report.doc.validate(holder);
            for s = B.sections
                tc.verifyNotEmpty(s.blocks, s.id);
                tc.verifyNotEmpty(s.title_tr, s.id);
                tc.verifyNotEqual(s.title_tr, s.title_en, s.id);
            end
        end

        function testUnknownsAreListedFirst(tc)
            M = maintPlanCase('M1');
            B = gbd.maint.document(M);
            tc.verifyEqual(B.sections(1).id, 'unknowns');
            page = pageOf('M1', 'en');
            tc.verifyLessThan(strfind(page, 'id="unknowns"'), strfind(page, 'id="description"'));
            for u = M.unknowns
                tc.verifySubstring(page, gbd.ui.esc(u.text_en(1:25)), u.id);
            end
        end

        function testDocumentFollowsTheRegulationsOrder(tc)
            % 14 CFR 33, Appendix A, A33.3: (a) maintenance (1) to (9), then (b) overhaul (2) to (7)
            order = {'description', 'servicing', 'schedule', 'line', 'trouble', 'order', 'tools', 'shop', 'limits', ...
                'torques', 'trial', 'storage'};
            B = gbd.maint.document(maintPlanCase('M1'));
            [there, at] = ismember(order, {B.sections.id});
            tc.verifyTrue(all(there));
            tc.verifyTrue(issorted(at));
            tc.verifyEqual(B.sections(end).id, 'sources');
        end

        function testDisclaimerOnEveryPage(tc)
            B = gbd.maint.document(maintPlanCase('M1'));
            tc.verifyEqual({B.foot_tr, B.foot_en}, {'Ön tasarım çıktısıdır. Onaylı bakım belgesi değildir.', ...
                'This is the output of a preliminary design. It is not an approved maintenance document.'});
            for lang = {'tr', 'en'}
                page = pageOf('M1', lang{1});
                foot = extractBetween(page, '@bottom-left{content:"', '"');
                tc.verifyEqual(foot{1}, B.(['foot_' lang{1}]), 'the margin of every printed page');
                % the claim, not the glossary's word for the rules: elverişlilik, airworthiness
                for word = {'uçuşa elverişli(?!lik)', 'üretime hazır', 'airworthy', 'ready for production'}
                    tc.verifyEmpty(regexpi(page, word{1}, 'once'), word{1});
                end
            end
        end

        function testNumbersOfTheHandbookAreThoseOfThePlan(tc)
            M = maintPlanCase('M1');
            page = visible(pageOf('M1', 'tr'));
            tc.verifySubstring(page, [gbd.ui.fmt(M.period.value, 'tr') ' çalışma saatinde']);
            w = M.wear(strcmp({M.wear.id}, 'tooth_stage1_pinion'));
            tc.verifySubstring(page, ['en az ' gbd.ui.fmt(w.limit, 'tr', 'Decimals', 3) ' mm']);
            t = M.torques(strcmp({M.torques.id}, 'joint_bolt'));
            tc.verifySubstring(page, [gbd.ui.fmt(t.torque_Nm, 'tr', 'Significant', 3) ' N·m']);
            f = M.monitoring(strcmp({M.monitoring.id}, 'mesh_stage1'));
            tc.verifySubstring(page, gbd.ui.fmt(f.hz, 'tr', 'Significant', 4));
            for j = M.jobs
                tc.verifySubstring(page, sprintf('%d. %s', j.no, j.title_tr));
            end
        end

        function testAnotherEnginesPracticeIsMarkedAsAnExample(tc)
            M = maintPlanCase('M1');
            B = gbd.maint.document(M);
            page = visible(pageOf('M1', 'en'));
            for word = {'501-D13', 'T74 (the military PT6A)', 'TPE331'}
                tc.verifySubstring(page, word{1});
            end
            s = B.sections(strcmp({B.sections.id}, 'schedule')).blocks{2};
            cells = s.data(:, 4);
            for c = cells.'
                tc.verifyFalse(contains(c{1}{2}, {'300', '7,000', '10,500', '12,000'}), c{1}{2});
            end
        end

        function testWordsOfTheHandbook(tc, arch)
            for lang = {'tr', 'en'}
                page = visible(pageOf(arch, lang{1}));
                left = regexp(page, '.{0,40}(%s|%%|NaN|\(\)| ,|\s\.(?=\s)|\.\.).{0,20}', 'match');
                tc.verifyEmpty(left, [arch ' ' lang{1} ': ' strjoin(left, ' | ')]);
                tc.verifyEmpty(rawIds(page, lang{1}));
                bare = regexprep(page, 'https?://\S+', '');
                tc.verifyEmpty(notationLeaks(bare));
                if strcmp(lang{1}, 'en')
                    tc.verifyEmpty(regexp(bare, '\S*[ığşİĞŞ]\S*', 'match'));
                end
            end
        end

        function testNamesInQuotesExist(tc)
            % a job, an event, a chapter or a page a text sends the reader to is there by that name
            M = maintPlanCase('M1');
            B = gbd.maint.document(M);
            T = gbd.tools.catalog('All');
            more = struct('tr', {{'Sıcaklık ve genleşme', 'Korumaya alındı, döndürme', ...
                'bilinmiyor', 'Hesaplandı', 'Yayımlanmış', 'Olay', 'Elle yazıldı', 'Tech topic: Oil changes', 'ISO 1328 Flank Tolerances'}}, ...
                'en', {{'Preserved, do not turn', 'not known', 'Calculated', 'Published', 'Event', ...
                'Written in', 'Tech topic: Oil changes', 'ISO 1328 Flank Tolerances'}});
            for lang = {'tr', 'en'}
                title = ['title_' lang{1}];
                known = [{M.jobs.(title)}, {M.events.(title)}, {B.sections.(title)}, {T.(title)}, more.(lang{1})];
                named = unique(regexp(visible(pageOf('M1', lang{1})), '(?<=“)[^”]+(?=”)', 'match'));
                tc.verifyEmpty(setdiff(named, known), lang{1});
                tc.verifyGreaterThan(numel(named), 8);
            end
        end

        function testSourcesNameADocumentOnce(tc)
            B = gbd.maint.document(maintPlanCase('M1'));
            list = B.sections(end).blocks{2};
            for text = [list.items_tr, list.items_en]
                for name = {'FAA-H-8083-32B', 'CR-135192', 'TM 55-2840-251-23 (', 'TM-2007-215019 ('}
                    tc.verifyLessThanOrEqual(count(text{1}, name{1}), 1 + 2 * strcmp(name{1}, 'CR-135192'), text{1});
                end
            end
            tc.verifyEqual(nnz(contains(list.items_tr, 'amt_powerplant_handbook')), 1);
        end

        function testDrawings(tc, arch)
            M = maintPlanCase(arch);
            F = gbd.maint.figures(M);
            tc.verifyEqual({F.id}, {'section', 'chance', 'period', 'share', 'lines'});
            fig = figure('Visible', 'off');
            closer = onCleanup(@() close(fig));
            for f = F
                for lang = {'tr', 'en'}
                    clf(fig);
                    ax = axes(fig); %#ok<LAXES>
                    tc.verifyNotEmpty(f.draw(ax, lang{1}), f.id);
                end
                if strcmp(f.id, 'chance')           % another size of the drawing keeps the numbers right
                    fig.Position(3:4) = [300 220];
                    drawnow;
                    shown = str2double(erase(ax.XTickLabel, ','));
                    tc.verifyEqual(shown(:), ax.XTick(:), 'the hours stand at their place');
                end
                if strcmp(f.id, 'section')
                    [~, list] = gbd.maint.section([], 'en', M.P);
                    shown = str2double({findobj(ax, 'Type', 'text').String});
                    tc.verifyEqual(sort(shown), 1:numel(list), 'every part has its number');
                end
            end
        end

        % ---- the files
        function testExcelReadsBack(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            M = maintPlanCase('M1');
            gbd.report.validateDataset(gbd.maint.datasets(M));
            for lang = {'tr', 'en'}
                r = gbd.maint.write(folder, M, lang{1}, 'Pdf', false);
                tc.verifyTrue(isfile(r.xlsx));
                back = gbd.maint.readBack(r, M, lang{1});
                tc.verifyTrue(back.ok, back.why_en);
                tc.verifyEmpty(back.diff);
            end
            % another plan is not what the file holds
            N = M;
            N.jobs(3).title_en = 'Another job';
            back = gbd.maint.readBack(r, N, 'en');
            tc.verifyFalse(back.ok);
            tc.verifyNotEmpty(back.why_tr);
        end

        function testHandbookAsAPageWithoutAPrinter(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            M = maintPlanCase('M0');
            r = gbd.maint.write(folder, M, 'tr', 'Excel', false, 'Print', @(~, ~) none());
            tc.verifyEqual({r.pdf, r.why, r.xlsx}, {'', 'no_edge', ''});
            tc.verifyTrue(isfile(r.html));
            tc.verifyTrue(gbd.maint.readBack(r, M, 'tr').ok);
        end

        function testHandbookAsPdf(tc)
            tc.assumeNotEmpty(gbd.report.edgePath(), 'Edge is not installed');
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            M = maintPlanCase('M1');
            r = gbd.maint.write(folder, M, 'tr', 'Excel', false);
            tc.verifyEqual(r.why, '');
            back = gbd.maint.readBack(r, M, 'tr');
            tc.verifyTrue(back.ok, back.why_en);
            tc.verifyGreaterThan(back.pages, 10);
            tc.verifyEmpty(r.html, 'the page is gone once it is printed');
        end

        function testWithoutADesign(tc)
            M = gbd.maint.plan([]);
            tc.verifyFalse(M.ok);
            tc.verifyEmpty(gbd.maint.datasets(M));
            tc.verifyEmpty(gbd.maint.figures(M));
            tc.verifyError(@() gbd.maint.document(M), 'gbd:maint:noDesign');
        end
    end
end

% ---------------------------------------------------------------- helpers

function res = resultOf(code)
if strcmp(code, 'P2')
    res = plainCase('M2');
else
    res = designCase(code);
end
end

function page = pageOf(code, lang)
% The handbook of a case as a web page, written once in a MATLAB session.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
key = [code lang];
if ~isKey(kept, key)
    kept(key) = gbd.report.doc.html(gbd.maint.document(maintPlanCase(code)), lang);
end
page = kept(key);
end

function [ok, why] = none()
[ok, why] = deal(false, 'no_edge');
end

function t = visible(page)
% The words of a page without its tags, style and pictures.
t = regexprep(page, {'(?s)<style.*?</style>', '</?(span|code|sub|sup|strong|a)\>[^>]*>', '<[^>]+>', '\s+'}, {' ', '', ' ', ' '});
t = strrep(strrep(strrep(strrep(t, '&lt;', '<'), '&gt;', '>'), '&quot;', '"'), '&amp;', '&');
end
