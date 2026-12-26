classdef ProdSheetTest < matlab.unittest.TestCase
    %PRODSHEETTEST The production sheet of a part (gbd.report.prodSheetHtml) and the production
    %   workbook (gbd.report.prodSheets, prodWorkbook), from the plan of prodFixture: every
    %   section of every part in both languages, the drawing and its numbered surfaces, what the
    %   sheet must say and must not say, long texts in print, the sheets, types and empty cells
    %   of the workbook.

    methods (Test)
        % ---- the sheet
        function testSheetHasEverySection(tc)
            Q = prodFixture();
            for lang = {'tr', 'en'}
                t = @(id) gbd.ui.str(['prodsheet_' id], lang{1});
                for k = 1:numel(Q.items)
                    it = Q.items(k);
                    what = [it.part.id ' ' lang{1}];
                    html = gbd.report.prodSheetHtml(Q, k, lang{1});
                    tc.verifyTrue(startsWith(html, '<!DOCTYPE html>'), what);
                    tc.verifySubstring(html, sprintf('<html lang="%s">', lang{1}));
                    tc.verifyTrue(endsWith(strtrim(html), '</html>'), what);
                    ids = {'part', 'material', 'steps', 'inspection', 'checks', 'open', 'sources'};
                    if strcmp(it.mfg, 'bought')
                        ids = {'part', 'purchase', 'steps', 'inspection', 'open', 'sources'};
                    end
                    names = strcat('sec_', ids);
                    if strcmp(it.mfg, 'bought')
                        names{3} = 'sec_steps_bought';
                    end
                    tc.verifyEqual(headings(html), [{t('watch')}, arrayfun(@(i) sprintf('%d%s', i, t(names{i})), ...
                        1:numel(ids), 'UniformOutput', false)], what);
                    % which part it is
                    tc.verifySubstring(section(html, 'sources'), gbd.ui.str('prodsheet_rule_route_order', lang{1}), what);
                    head = textOf(between(html, '<header>', '</header>'));
                    for s = {it.part.(['name_' lang{1}]), it.part.partNo, Q.design_line, Q.project, ...
                            [t('qty') sprintf('%d', it.part.qty)]}
                        tc.verifySubstring(head, s{1}, what);
                    end
                    % every step with its number and an empty cell to sign, every inspection
                    body = section(html, 'steps');
                    for o = it.route.ops
                        tc.verifySubstring(body, sprintf('<td class="num">%d</td><td><strong>%s</strong>', o.no, ...
                            gbd.ui.esc(o.(['name_' lang{1}]))), what);
                    end
                    tc.verifyEqual(count(body, '<td class="fill"></td>'), numel(it.route.ops), what);
                    I = it.inspection(strcmp({it.inspection.state}, 'planned'));
                    body = section(html, 'inspection');
                    tc.verifyEqual(count(body, '<td class="fill"></td>'), numel(I), what);
                    for c = reshape(I, 1, [])
                        tc.verifySubstring(textOf(body), c.(['name_' lang{1}]), what);
                    end
                    tc.verifyEqual(html, gbd.report.prodSheetHtml(Q, k, lang{1}), 'the same page again');
                end
            end
            tc.verifyError(@() gbd.report.prodSheetHtml(Q, 1, 'de'), 'gbd:report:lang');
        end

        function testValuesOfTheSheet(tc)
            % the planet, written out in Turkish: tolerances keep their digits
            Q = prodFixture();
            html = gbd.report.prodSheetHtml(Q, 1, 'tr');
            text = regexprep(textOf(section(html, 'inspection')), '\s+', ' ');
            tc.verifySubstring(text, 'en çok 5,9 µm');
            tc.verifySubstring(text, '99,95 – 100,05 mm');
            tc.verifySubstring(text, 'en az 30 HRC');
            tc.verifySubstring(text, 'sayısal sınır yok');
            tc.verifySubstring(text, '160 Diş muayenesi');
            text = regexprep(textOf(section(html, 'material')), '\s+', ' ');
            B = Q.items(1).blank;
            for s = {'Pyrowear 53', '0,5 – 0,7 mm', '0,65 – 0,85 mm', '550 HV', '58 – 63 HRC', 'MQ', '5,4 saat', ...
                    'dövme, göbeği ve gövdesi kalıpta biçimlenmiş', sprintf('Ø%s', gbd.ui.fmt(B.D, 'tr'))}
                tc.verifySubstring(text, s{1});
            end
            text = textOf(section(html, 'part'));
            for s = {'Diş sayısı z37', 'Normal modül mn2 mm', 'Diş ucu çapı da78 mm', 'düz diş'}
                tc.verifySubstring(regexprep(text, '\s+', ' '), s{1});
            end
            % the time of one piece, without that of the forge shop
            K = Q.items(1).cost;
            tc.verifySubstring(textOf(section(html, 'steps')), sprintf('%s dakikadır (%s saat)', ...
                gbd.ui.fmt(K.time_min, 'tr'), gbd.ui.fmt(round(K.time_min / 60, 1), 'tr')));
            tc.verifySubstring(section(html, 'steps'), 'dış hizmet');
            % its range from shop to shop, and that the standards were not read
            tc.verifySubstring(textOf(section(html, 'steps')), sprintf(gbd.ui.str('prodsheet_time_range', 'tr'), ...
                gbd.ui.fmt(round(K.time_lo / 60, 1), 'tr'), gbd.ui.fmt(round(K.time_hi / 60, 1), 'tr')));
            tc.verifySubstring(textOf(section(html, 'steps')), gbd.ui.str('prodsheet_spec_note', 'tr'));
            % how many times the finished part the blank weighs
            tc.verifySubstring(regexprep(textOf(section(html, 'material')), '\s+', ' '), ...
                ['Ham parça / bitmiş parça' gbd.ui.fmt(round(B.V_blank / B.V_part, 2), 'tr')]);
            % a value never reads as its limit, and a method the app assumes leaves the limit as it is
            [Q.items(1).dfm(1).value, Q.items(1).dfm(1).limit] = deal(1.49996, 1.5);
            tag = gbd.ui.str('prodsheet_unverified', 'tr');
            Q.items(1).inspection(1).source_tr = 'Sınır: ISO 1328-1. Yöntem: uygulamanın varsayımı: bütün dişler';
            Q.items(1).inspection(2).source_tr = 'Sınır: uygulamanın varsayımı: 4. sınıf. Yöntem: katalog';
            html = gbd.report.prodSheetHtml(Q, 1, 'tr');
            tc.verifySubstring(section(html, 'checks'), '<td class="num">1,49996</td><td class="num">1,5<');
            rows = regexp(section(html, 'inspection'), '<tr><td.*?</tr>', 'match');
            tc.verifyEqual(contains(rows(1:2), tag), [false true]);
            % the mark is explained once, at its first place
            note = gbd.ui.str('prodsheet_unverified_note', 'tr');
            tc.verifyEqual([contains(section(html, 'inspection'), note), contains(section(html, 'checks'), note)], [true false]);
            tc.verifySubstring(section(gbd.report.prodSheetHtml(Q, 4, 'tr'), 'checks'), note);
            % the helical pinion names its hand
            tc.verifySubstring(textOf(gbd.report.prodSheetHtml(Q, 3, 'en')), '15° right hand');
        end

        function testDrawingNumbersItsSurfaces(tc)
            Q = prodFixture();
            for k = 1:numel(Q.items)
                p = Q.items(k).part;
                body = section(gbd.report.prodSheetHtml(Q, k, 'tr'), 'part');
                tc.verifyEqual(count(body, '<svg '), 1, p.id);
                tc.verifyEmpty(regexp(body, 'NaN|Inf', 'match'), p.id);
                S = p.surfaces(~ismember({p.surfaces.type}, {'bolt_hole', 'dowel_hole'}));    % beside the cut
                if isempty(S)
                    tc.verifyFalse(contains(body, 'class="ball"'), p.id);
                    continue
                end
                drawn = regexp(body, 'class="ballno"[^>]*>(\d+)<', 'tokens');
                listed = regexp(body, 'class="ballnote">(\d+)<', 'tokens');
                tc.verifyEqual(sort(str2double([drawn{:}])), 1:numel(drawn), p.id);
                tc.verifyEqual(str2double([listed{:}]), 1:numel(drawn), p.id);
                % surfaces of the same size at several places are one row
                key = arrayfun(@(s) sprintf('%s %g %g %g', s.type, s.d, s.z0, s.z1), S, 'UniformOutput', false);
                tc.verifyEqual(numel(drawn), numel(unique(key)), [p.id ': every surface is numbered']);
            end
            % a nitrided surface has its hardness in HV, a surface of a new type a plain name
            Q.items(2).grade.case_HV = 850;
            Q.items(2).grade.note_tr = 'Bir nitrürleme çeliğidir.';
            Q.items(2).part.surfaces(1).type = 'new_type';
            ring = gbd.report.prodSheetHtml(Q, 2, 'tr');
            tc.verifySubstring(textOf(section(ring, 'material')), 'yaklaşık 850 HV');
            tc.verifySubstring(textOf(section(ring, 'material')), 'Malzeme notu: Bir nitrürleme çeliğidir.');
            tc.verifySubstring(section(ring, 'part'), ['<td>' gbd.ui.str('prodsheet_surface_other', 'tr') '</td>']);
            carrier = textOf(section(gbd.report.prodSheetHtml(Q, 6, 'tr'), 'part'));
            tc.verifySubstring(carrier, 'Pim deliği (4 adet)');
            tc.verifySubstring(carrier, 'H7');
            % without proposals the sheet says why it has no fits
            Q.settings.proposals = [];
            body = section(gbd.report.prodSheetHtml(Q, 6, 'tr'), 'part');
            tc.verifySubstring(textOf(body), gbd.ui.str('prodsheet_no_proposals', 'tr'));
            tc.verifyFalse(contains(body, [gbd.ui.str('prodsheet_col_fit', 'tr') '</th>']));
        end

        function testPartEnteredByItsSizes(tc)
            % a housing half of three sizes has no drawing: its sizes stand there, and the
            % finding about its volume
            Q = prodFixture();
            p = gbd.prod.manualPart('housing', struct('D', 280, 'L', 160, 'wall', 5));
            Q.items(7).part = p;
            Q.items(7).blank = gbd.prod.blank(p, 'casting');
            html = gbd.report.prodSheetHtml(Q, 7, 'tr');
            tc.verifyFalse(contains(html, '<svg '));
            text = textOf(section(html, 'part'));
            tc.verifySubstring(text, gbd.ui.str('prodsheet_no_drawing', 'tr'));
            tc.verifySubstring(text, '280 mm');
            tc.verifySubstring(textOf(html), p.findings.msg_tr);
            % it has no number yet, and its id is not shown
            tc.verifySubstring(textOf(between(html, '<header>', '</header>')), gbd.ui.str('prodsheet_no_part_no', 'tr'));
            tc.verifyFalse(contains(html, p.id));
            % a shaft of three sizes has one
            Q.items(5).part = gbd.prod.manualPart('shaft', struct('d_o', 80, 'd_i', 50, 'L', 300));
            tc.verifySubstring(gbd.report.prodSheetHtml(Q, 5, 'en'), '<svg ');
        end

        function testDisclaimerAndScopeLine(tc)
            Q = prodFixture();
            for lang = {'tr', 'en'}
                for k = 1:numel(Q.items)
                    html = gbd.report.prodSheetHtml(Q, k, lang{1});
                    said = gbd.ui.str('production_disclaimer', lang{1});
                    tc.verifySubstring(textOf(between(html, '<header>', '</header>')), said);
                    tc.verifySubstring(html, ['@bottom-left{content:"' said '"']);
                    open = textOf(section(html, 'open'));
                    tc.verifySubstring(open, Q.uncovered.(['name_' lang{1}]));
                    tc.verifySubstring(open, gbd.ui.upperFirst(Q.uncovered.(['reason_' lang{1}]), lang{1}));
                end
            end
            % a subject of another part is not on the sheet; with none the sheet says so
            Q.uncovered.part = 'ring';
            Q.items(8).inspection = Q.items(8).inspection([]);
            open = textOf(section(gbd.report.prodSheetHtml(Q, 8, 'tr'), 'open'));
            tc.verifyFalse(contains(open, Q.uncovered.name_tr));
            tc.verifySubstring(open, gbd.ui.str('prodsheet_open_none', 'tr'));
        end

        function testFindingsStandAtTheTop(tc)
            Q = prodFixture();
            ring = textOf(section(gbd.report.prodSheetHtml(Q, 2, 'tr'), 'watch'));
            tc.verifySubstring(ring, 'Nitrürleme derinliği. Derinlik 0,6 mm sınırını aşar: derin nitrürleme.');
            pin = gbd.report.prodSheetHtml(Q, 4, 'tr');
            tc.verifySubstring(textOf(section(pin, 'watch')), 'Ne yapmalı? Ölçüyü sınırın içine alın.');
            % the planet has no finding, but subjects that were not evaluated
            planet = gbd.report.prodSheetHtml(Q, 1, 'tr');
            tc.verifySubstring(planet, '<section class="watch amber">');
            text = textOf(section(planet, 'watch'));
            tc.verifySubstring(text, gbd.ui.str('prodsheet_watch_none', 'tr'));
            tc.verifySubstring(text, 'Değerlendirilemeyen konu sayısı: 2. Nedenleri Bölüm 6 içinde yazıyor.');
            tc.verifyNotEmpty(regexp(planet, '<h2><span>6</span>Değerlendirilemeyen', 'once'));
            % a limit that is an assumption is marked, another is not
            body = section(pin, 'checks');
            rows = regexp(body, '<tr>.*?</tr>', 'match');
            tag = gbd.ui.str('prodsheet_unverified', 'tr');
            tc.verifyTrue(contains(rows{contains(rows, 'Uzunluk/çap')}, tag));
            tc.verifyFalse(contains(rows{contains(rows, 'Jant oranı')}, tag));
        end

        function testNoPriceOnTheSheet(tc)
            Q = prodFixture();
            for k = 1:numel(Q.items)
                for i = 1:numel(Q.items(k).cost.lines)
                    [Q.items(k).cost.lines(i).price, Q.items(k).cost.lines(i).cost] = deal(98765, 87654);
                end
                Q.items(k).cost.cost = 76543;
                text = textOf(gbd.report.prodSheetHtml(Q, k, 'tr'));
                tc.verifyEmpty(regexpi(text, 'fiyat|ücret|tutar|TRY|98\.?765|87\.?654|76\.?543', 'match'), Q.items(k).part.id);
                text = textOf(gbd.report.prodSheetHtml(Q, k, 'en'));
                tc.verifyEmpty(regexp(text, '[Pp]rice|[Cc]ost|TRY|98,?765|87,?654|76,?543', 'match'), Q.items(k).part.id);
            end
        end

        function testSkippedOperationsAreShown(tc)
            Q = prodFixture();
            for lang = {'tr', 'en'}
                body = section(gbd.report.prodSheetHtml(Q, 2, lang{1}), 'steps');
                at = strfind(body, gbd.ui.str('prodsheet_skipped', lang{1}));
                tc.assertNotEmpty(at);
                T = gbd.prod.data('operations');
                for s = Q.items(2).route.skipped
                    name = char(T.(['name_' lang{1}])(T.op == s.op));
                    tc.verifyFalse(contains(body(1:at(1)), ['<strong>' name '</strong>']), 'not among the steps');
                    tc.verifySubstring(body(at(1):end), ['<strong>' name '</strong>']);
                    tc.verifySubstring(textOf(body(at(1):end)), gbd.ui.upperFirst(s.(['why_' lang{1}]), lang{1}));
                end
            end
            tc.verifyFalse(contains(gbd.report.prodSheetHtml(Q, 1, 'tr'), gbd.ui.str('prodsheet_skipped', 'tr')));
            % the step the user added says so
            tc.verifySubstring(gbd.report.prodSheetHtml(Q, 5, 'tr'), gbd.ui.str('prodsheet_by_user', 'tr'));
        end

        function testNotEvaluatedNeverReadsAsPassed(tc)
            Q = prodFixture();
            reason = {'ölçü bilinmiyor', 'the size is not known'};
            it = Q.items(7);
            for f = {'dfm', 'inspection'}
                [it.(f{1}).state] = deal('not_evaluated');
                [it.(f{1}).reason_tr] = deal(reason{1});
                [it.(f{1}).reason_en] = deal(reason{2});
            end
            [it.dfm.evidence_tr] = deal('');
            [it.dfm.evidence_en] = deal('');
            it.route.checks = it.route.checks([]);
            it.heat.checks = it.heat.checks([]);
            Q.items(7) = it;
            words = {'tr', '\<uygun\>(?! değil)|uyarı vermedi', 'Ölçü bilinmiyor'; 'en', 'passed|no warning', 'The size is not known'};
            for w = words.'
                html = gbd.report.prodSheetHtml(Q, 7, w{1});
                text = strrep(textOf(html), gbd.ui.str('prodsheet_open_intro', w{1}), '');
                tc.verifyEmpty(regexpi(text, w{2}, 'match'), w{1});
                tc.verifyEqual(count(textOf(section(html, 'open')), w{3}), numel(it.dfm) + numel(it.inspection));
                tc.verifyFalse(contains(html, 'class="pass"'));
                tc.verifyFalse(contains(section(html, 'inspection'), 'class="fill"'), 'nothing to measure');
            end
        end

        function testNoRawIds(tc)
            Q = prodFixture();
            Q.design_line = 'M1, z_1/z_2 31/112, z_s/z_p/z_r 45/37/119, m_n 2 mm';   % as the part plan has it
            for lang = {'tr', 'en'}
                for k = 1:numel(Q.items)
                    text = textOf(strrep(gbd.report.prodSheetHtml(Q, k, lang{1}), '</', ' </'));   % cells apart
                    tc.verifyEmpty(notationLeaks(text), Q.items(k).part.id);
                    tc.verifyEmpty(rawIds(text, lang{1}), Q.items(k).part.id);
                    tc.verifyEmpty(regexp(text, '\\|%[sd]', 'match'), Q.items(k).part.id);
                    if strcmp(lang{1}, 'en')
                        tc.verifyEmpty(regexp(erase(text, Q.project), '[ığşİĞŞ]', 'match'), Q.items(k).part.id);
                    end
                end
                X = gbd.report.prodSheets(Q, lang{1});
                for x = X
                    c = x.cells(cellfun(@ischar, x.cells));
                    tc.verifyEmpty(notationLeaks(strjoin(c, ' | ')), x.name);
                end
            end
        end

        function testBoughtPartHasAShortSheet(tc)
            Q = prodFixture();
            html = gbd.report.prodSheetHtml(Q, 8, 'tr');
            text = textOf(section(html, 'purchase'));
            for s = {'NU 216 ECP', 'SKF', '140 mm', gbd.ui.str('prodsheet_purchase_intro', 'tr')}
                tc.verifySubstring(text, s{1});
            end
            tc.verifyFalse(contains(html, gbd.ui.str('prodsheet_sec_material', 'tr')));
            tc.verifyFalse(contains(html, gbd.ui.str('prodsheet_blank_chip', 'tr')));
            tc.verifyFalse(contains(text, gbd.ui.str('prodsheet_not_selected', 'tr')));
            tc.verifyLessThan(numel(html), numel(gbd.report.prodSheetHtml(Q, 2, 'tr')));
            % a bearing that nobody has selected yet must not be ordered
            Q.items(8).part.representative = true;
            tc.verifySubstring(gbd.report.prodSheetHtml(Q, 8, 'tr'), gbd.ui.str('prodsheet_not_selected', 'tr'));
        end

        function testLongTextsWrap(tc)
            % long texts and a word without a space: fixed columns, words that may break and,
            % with Edge, a whole A4 PDF of several pages
            Q = prodFixture();
            long = repmat('Yüzeydeki gerilme giderilir, çatlak başlangıcı önlenir ve ölçü korunur. ', 1, 12);
            for i = 1:numel(Q.items(1).route.ops)
                Q.items(1).route.ops(i).why_tr = long;
            end
            Q.items(1).inspection(1).method_tr = repmat('uzunkelime', 1, 20);
            html = gbd.report.prodSheetHtml(Q, 1, 'tr');
            tc.verifySubstring(html, 'table-layout:fixed');
            tc.verifySubstring(html, 'overflow-wrap:anywhere');
            tc.verifySubstring(html, '@page{size:A4');
            tc.verifySubstring(html, 'thead{display:table-header-group}');
            if isempty(gbd.report.edgePath())
                return
            end
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            page = fullfile(folder, 'dişli.html');
            gbd.io.writeAtomic(page, html);
            pdf = fullfile(folder, 'dişli.pdf');
            [ok, why] = gbd.report.printPdf(page, pdf);
            tc.assertTrue(ok, why);
            fid = fopen(pdf, 'r');
            bytes = fread(fid, [1 Inf], 'uint8=>char');
            fclose(fid);
            boxes = regexp(bytes, '/MediaBox\s*\[\s*0 0 ([\d.]+) ([\d.]+)', 'tokens');
            tc.verifyGreaterThanOrEqual(numel(boxes), 4);
            for b = boxes
                tc.verifyEqual(str2double(b{1}), [595.3 841.9], 'AbsTol', 1.5, 'A4 upright');
            end
        end

        % ---- the workbook
        function testWorkbookSheetsAndTypes(tc)
            Q = prodFixture();
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            W = gbd.prod.columns();
            for lang = {'tr', 'en'}
                file = fullfile(folder, ['üretim ' lang{1} '.xlsx']);
                tc.verifyEqual(gbd.report.prodWorkbook(file, Q, lang{1}), file);
                tc.verifyEqual(cellstr(sheetnames(file)).', {W.(['label_' lang{1}])});
                for w = W
                    X = readcell(file, 'Sheet', w.(['label_' lang{1}]));
                    c = gbd.prod.columns(w.id);
                    C = gbd.prod.rows(Q, w.id, lang{1});
                    tc.verifyEqual(X(1, :), {c.(['label_' lang{1}])}, w.id);
                    tc.verifyGreaterThanOrEqual(size(X, 1), size(C, 1) + 1, w.id);
                    for j = 1:numel(c)
                        for i = 1:size(C, 1)
                            what = sprintf('%s %s %d', w.id, c(j).id, i);
                            x = X{i + 1, j};
                            if strcmp(c(j).type, 'number') && isnan(C{i, j}) || isempty(C{i, j})
                                tc.verifyTrue(isscalar(x) && ismissing(x), what);
                            elseif strcmp(c(j).type, 'number')
                                tc.verifyEqual(x, C{i, j}, what);
                            elseif strcmp(c(j).type, 'state')
                                tc.verifyEqual(x, gbd.ui.str(['production_state_' C{i, j}], lang{1}), what);
                            else
                                tc.verifyEqual(x, C{i, j}, what);
                            end
                        end
                    end
                end
                % the notes below the summary, after an empty row
                X = readcell(file, 'Sheet', 1);
                n = numel(Q.items) + 2;
                tc.verifyTrue(all(cellfun(@(c) isscalar(c) && ismissing(c), X(n + 1, :))));
                tc.verifyEqual(X{n + 2, 1}, gbd.ui.str('production_disclaimer', lang{1}));
                tc.verifyTrue(any(contains(X(n + 2:end, 1), Q.design_line)));
            end
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
            % the same plan gives the same file, and an earlier one is replaced
            before = bytesOf(file);
            gbd.report.prodWorkbook(file, Q, 'en');
            tc.verifyEqual(bytesOf(file), before);
            tc.verifyError(@() gbd.report.prodWorkbook(fullfile(folder, 'none', 'a.xlsx'), Q, 'tr'), 'gbd:io:write');
            tc.verifyError(@() gbd.report.prodSheets(Q, 'de'), 'gbd:report:lang');
        end

        function testMissingPriceIsAnEmptyCell(tc)
            Q = prodFixture();
            X = gbd.report.prodSheets(Q, 'tr');
            c = gbd.prod.columns('cost');
            at = @(id) strcmp({c.id}, id);
            C = X(7).cells(2:end, :);
            gone = strcmp(C(:, at('state')), 'Fiyat eksik');
            tc.verifyEqual(nnz(gone), numel(Q.total.missing));
            tc.verifyTrue(all(cellfun(@isempty, C(gone, at('price'))) & cellfun(@isempty, C(gone, at('cost')))));
            s = gbd.prod.columns('summary');
            total = X(1).cells(numel(Q.items) + 2, :);
            tc.verifyEmpty(total{strcmp({s.id}, 'cost')}, 'no total without every price');
            tc.verifyTrue(any(contains(X(1).cells(end - 6:end, 1), sprintf('Fiyatı olmayan kalem sayısı: %d.', ...
                numel(Q.total.missing)))));
            % a price of zero the user has entered is a number
            Q.items(1).cost.lines(1).price = 0;
            Q.items(1).cost.lines(1).cost = 0;
            Q.items(1).cost.lines(1).missing = false;
            C = gbd.report.prodSheets(Q, 'tr');
            tc.verifyEqual(C(7).cells{2, at('price')}, 0);
            tc.verifyEqual(C(7).cells{2, at('state')}, gbd.ui.str('production_state_given', 'tr'));
        end
    end
end

function s = between(html, a, b)
% The part of the page from a to the next b.
from = strfind(html, a);
to = strfind(html, b);
s = html(from(1):to(find(to > from(1), 1)) - 1);
end

function s = section(html, id)
% The section of the page with the class id.
s = regexp(html, ['<section class="' id '[^"]*">.*?</section>'], 'match', 'once');
end

function h = headings(html)
% The texts of the section headings in their order.
h = cellfun(@textOf, regexp(html, '<h2>.*?</h2>', 'match'), 'UniformOutput', false);
end

function b = bytesOf(file)
fid = fopen(file, 'r');
b = fread(fid, [1 Inf], '*uint8');
fclose(fid);
end
