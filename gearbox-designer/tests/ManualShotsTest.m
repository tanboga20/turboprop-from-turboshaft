classdef ManualShotsTest < matlab.unittest.TestCase
%MANUALSHOTSTEST The screenshots of the manual, taken by gbman.shots.
%   The lists of tests/fixtures/manual_shots hold a screenshot of every setup
%   (gbman.setups) and of a worked example. The class setup takes all of them in Turkish and
%   one of the study and one of a calculator in English; a design of the library is searched
%   once (gbman.design). Every setup gives its state; the number of a callout stands on the
%   control it names, also on a page that had to be scrolled, by the colours of the
%   picture; a drawing with two vertical axes shows both curves; no picture, and no text of
%   its window, holds a folder of this computer, a date or the name of a program, and a
%   window that shows one gives no picture; the two languages give two pictures of the same
%   controls; a list that does not hold is an error that names it.
%   On a screen too small for the window the class is left out (assumption).

    properties
        Tr          % the screenshots in Turkish (gbman.shots)
        En          % those taken in English too
    end

    properties (Constant)
        ENGLISH = {'design_engine_steps', 'calc_bolt_page'}
    end

    methods (TestClassSetup)
        function takeThem(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'manual')));
            try
                tc.Tr = gbman.shots('tr', newFolder(tc), {}, 'Root', lists());
                tc.En = gbman.shots('en', newFolder(tc), tc.ENGLISH, 'Root', lists());
            catch err
                tc.assumeNotEqual(err.identifier, 'gbman:screen', err.message);
                rethrow(err);
            end
        end
    end

    methods (Test)
        function testEverySetupRuns(tc)
            S = tc.Tr;
            tc.verifyEmpty(setdiff([gbman.setups(), {'m16'}], {S.setup}), 'a setup without a screenshot');
            for s = S
                img = imread(s.file);
                tc.verifyEqual(size(img), [s.size([2 1]), 3], s.name);
                tc.verifyGreaterThan(numel(unique(img(:))), 20, s.name);    % not a blank page
            end
            whole = [1440 800];                 % the window, and the page of a tool within it
            tc.verifyEqual(shotOf(S, 'start_window_fresh').size, whole * S(1).scale);
            tc.verifyLessThan(shotOf(S, 'calc_bolt_page').size(1), (whole(1) - 200) * S(1).scale);
            % the goal stands beside the steps of the engine's page
            tc.verifyLessThan(shotOf(S, 'design_engine_steps').size(1), (whole(1) - 200) * S(1).scale);
            shows(tc, S, 'design_engine_steps', gbd.ui.str('goalpage_panel', 'tr'));
            % the states, by what the window says
            mass = @(name) [gbd.ui.fmt(gbman.design(name).R.best.mass.total, 'tr', 'Decimals', 2)];
            shows(tc, S, 'design_result_card', [mass('study') ' kg']);
            shows(tc, S, 'design_history_run', mass('study'));
            shows(tc, S, 'design_arch_ct7', mass('ct7'));
            shows(tc, S, 'design_arch_pt6a', mass('pt6a'));
            shows(tc, S, 'start_window_search', gbd.ui.str('tool_calc_gearpair_title', 'tr'));
            shows(tc, S, 'start_window_about', gbd.version());
            c = @(name) gbman.example('calc_bolt', name, lists()).out.headline.value;
            shows(tc, S, 'calc_bolt_page', gbd.ui.fmt(c('default'), 'tr'));
            shows(tc, S, 'calc_bolt_m16', gbd.ui.fmt(c('m16'), 'tr'));
            tc.verifyTrue(any(contains(shotOf(S, 'calc_gearpair_design').texts, ...
                extractBefore(gbd.ui.str('page_source_design', 'tr'), '%s'))));
        end

        function testCalloutSitsOnItsControl(tc)
            for s = [tc.Tr, tc.En]
                img = double(imread(s.file));
                for k = 1:numel(s.callouts)
                    c = s.callouts(k);
                    what = sprintf('%s, %s', s.name, c.key);
                    tc.verifyGreaterThanOrEqual(c.box, [1 1 1 1] - 3, what);
                    tc.verifyLessThanOrEqual(c.box, s.size([1 2 1 2]) + 3, what);
                    gap = max([c.box(1:2) - c.at; c.at - c.box(3:4); 0 0]);
                    tc.verifyLessThanOrEqual(hypot(gap(1), gap(2)), 16 * s.scale + 1, what);
                    p = squeeze(img(c.at(2), max(1, c.at(1) - round(9 * s.scale)), :))';
                    tc.verifyLessThan(max(abs(p - [201 62 10])), 40, what);     % its disc
                    for j = 1:k - 1
                        tc.verifyGreaterThan(norm(c.at - s.callouts(j).at), 24 * s.scale, what);
                    end
                end
            end
            % the control itself, by its colour: a button, and the heading of a panel further
            % down the page
            blue = 255 * gbd.tools.Page.BLUE;
            tc.verifyGreaterThan(share(tc.Tr, 'calc_bolt_page', 'page_compute', blue), 0.5);
            tc.verifyGreaterThan(share(tc.En, 'calc_bolt_page', 'page_compute', blue), 0.5);
            tc.verifyGreaterThan(share(tc.Tr, 'design_engine_steps', 'ui_compute', blue), 0.5);
            % no box wider or higher than its control, whatever colour the letters beside it have
            box = shotOf(tc.Tr, 'calc_lube_page').callouts(2).box;
            tc.verifyLessThan(box([3 4]) - box([1 2]), [120 40] * tc.Tr(1).scale);
            % a field by its border, further down a page and on one with a scroll bar below it
            fields = {'calc_bolt_page', 'in.FA_N'; 'design_engine_limits', 'in.SH_min'; ...
                'design_engine_limits', 'in.SF_min'; 'calc_lube_page', 'in.dT_K'};
            for k = 1:size(fields, 1)
                tc.verifyTrue(hasBorder(tc.Tr, fields{k, :}), strjoin(fields(k, :), ', '));
            end
            tc.verifyGreaterThan(share(tc.Tr, 'calc_bolt_checks', 'page_panel_scope', [244 246 249]), 0.6);
        end

        function testDrawingIsWhole(tc)
            % the curves of the two axes one above the other, both there and both from end to end
            s = shotOf(tc.Tr, 'calc_shaft_page');
            img = double(imread(s.file));
            curve = max(abs(img - reshape([0 114 189], 1, 1, 3)), [], 3) < 12;
            at = find(any(curve, 2));
            tc.assertNotEmpty(at);
            upper = (1:size(curve, 1)).' < mean(at([1 end]));
            for half = [upper, ~upper]
                tc.verifyGreaterThan(nnz(any(curve(half, :), 1)), 300 * s.scale);    % columns it runs through
            end
        end

        function testCalloutThatIsNotThere(tc)
            % a control of another tool (its text is of that page alone), a key of no text, a page
            % without that property
            words = struct2cell(gbd.ui.str('tr'));
            tc.assertEqual(nnz(strcmp(words, gbd.ui.str('ui_load_example', 'tr'))), 1);
            for key = {'ui_load_example', 'no_such_text', 'in.nothing', 'page.Nothing'}
                root = tc.list('calc_bolt', {['calc_bolt_x;calc.bolt;empty;' key{1} ';;']});
                tc.verifyError(@() gbman.shots('tr', newFolder(tc), {}, 'Root', root), 'gbman:callout', key{1});
            end
        end

        function testNoDateNoPath(tc)
            today = {char(datetime('now', 'Format', 'dd.MM.yyyy')), char(datetime('now', 'Format', 'yyyy-MM-dd'))};
            day = datetime(2026, 12, 22);              % a source read on that day is not its clock
            tc.verifyEqual(gbman.showsToday({'Kaynak: skf.com/hiz (2026-12-22)', 'skf.com (okuma 2026-12-22).', ...
                'data/bearings.csv, https://a.com/6010, 2026-12-22', '2026-12-22 10:30:00', '2026-12-22', '22.12.2026 10:30'}, day), ...
                [false false false true true true]);
            for s = [tc.Tr, tc.En]
                tc.verifyEqual(chunksOf(s.file), {'IDAT', 'IEND', 'IHDR'}, s.name);     % pixels alone
                tc.verifyFalse(any(gbman.showsToday(s.texts)) || any(contains(s.texts, {tempdir, pwd, '\Users\'})), s.name);
            end
            shows(tc, tc.Tr, 'reports_report_folder', 'C:\Tasarımlar\T700');
            shows(tc, tc.Tr, 'design_result_card', '10:30');
            % a window that shows one gives no picture
            folder = newFolder(tc);
            for text = [{fullfile(tempdir, 'rapor.html')}, today(1)]
                say = @(app, ~) setStatus(app, text{1}, 'info');
                tc.verifyError(@() gbman.shots('tr', folder, {'calc_bolt_page'}, 'Root', lists(), 'Before', say), ...
                    'gbman:private', text{1});
            end
            tc.verifyEmpty(dir(fullfile(folder, '*.png')));
        end

        function testBothLanguagesDiffer(tc)
            tc.verifyEqual(sort({tc.En.name}), sort(tc.ENGLISH));
            for e = tc.En
                t = shotOf(tc.Tr, e.name);
                tc.verifyEqual({e.callouts.key}, {t.callouts.key}, e.name);
                tc.verifyFalse(isequal(imread(e.file), imread(t.file)), e.name);
                E = gbd.tools.catalog();
                E = E(strcmp({E.id}, e.tool));
                tc.verifyTrue(any(contains(t.texts, E.summary_tr)) && any(contains(e.texts, E.summary_en)), e.name);
                tc.verifyFalse(any(contains(t.texts, E.summary_en)) || any(contains(e.texts, E.summary_tr)), e.name);
            end
        end

        function testListThatDoesNotHold(tc)
            shoot = @(root) gbman.shots('tr', newFolder(tc), {}, 'Root', root);
            bad = {'calc_bolt', {'calc_bolt_x;calc.nothing;empty;;;'}, 'gbman:shots'      % no such tool
                'calc_bolt', {'other_x;calc.bolt;empty;;;'}, 'gbman:shots'                % a name of another chapter
                'calc_bolt', repmat({'calc_bolt_x;calc.bolt;empty;;;'}, 1, 2), 'gbman:shots'  % a name used twice
                'design_view', {'design_view_x;design.view;nothing;;;'}, 'gbman:setups'   % no such setup
                'calc_bolt', {'calc_bolt_x;calc.bolt;nothing;;;'}, 'gbman:example'};      % no such example
            for k = 1:size(bad, 1)
                root = tc.list(bad{k, 1}, bad{k, 2});
                tc.verifyError(@() shoot(root), bad{k, 3}, bad{k, 2}{1});
            end
            tc.verifyError(@() gbman.shots('tr', newFolder(tc), {'calc_bolt_none'}, 'Root', lists()), 'gbman:shots');
            tc.verifyEmpty(shoot(tc.list('calc_bolt', {})));    % nothing listed, no window
        end
    end

    methods (Access = private)
        function root = list(tc, chapter, rows)
            % A folder of sources: one written chapter and its list of screenshots.
            root = newFolder(tc);
            write = @(file, format, varargin) gbd.io.writeAtomic(fullfile(root, file), sprintf(format, varargin{:}));
            for folder = {'tr', 'en', 'shots'}
                mkdir(root, folder{1});
            end
            write('chapters.csv', 'chapter;part;tool\n%s;3;%s\n', chapter, strrep(chapter, '_', '.'));
            write(['tr/' chapter '.md'], '# x\n');
            write(['en/' chapter '.md'], '# x\n');
            write(['shots/' chapter '.csv'], '%s\n', 'shot;tool;setup;callouts;caption_tr;caption_en', ...
                rows{:});
        end
    end
end

function root = lists()
root = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'manual_shots');
end

function folder = newFolder(tc)
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = f.Folder;
end

function s = shotOf(S, name)
s = S(strcmp({S.name}, name));
end

function shows(tc, S, name, text)
% The window of the screenshot showed text.
tc.verifyTrue(any(contains(shotOf(S, name).texts, text)), sprintf('%s: %s', name, text));
end

function f = share(S, name, key, color)
% The part of the box of a callout that has a colour.
s = shotOf(S, name);
b = s.callouts(strcmp({s.callouts.key}, key)).box;
img = double(imread(s.file));
part = img(max(1, b(2)):min(end, b(4)), max(1, b(1)):min(end, b(3)), :);
near = max(abs(part - reshape(color, 1, 1, 3)), [], 3) <= 6;
f = mean(near(:));
end

function tf = hasBorder(S, name, key)
% Whether a dark line runs along the upper and the lower edge of the box of a callout.
s = shotOf(S, name);
b = s.callouts(strcmp({s.callouts.key}, key)).box;
img = mean(double(imread(s.file)), 3);
line = @(row) min(mean(img(row - 1:row + 1, b(1) + 5:b(3) - 5), 2));
tf = line(b(2)) < 200 && line(b(4)) < 200;
end

function names = chunksOf(file)
% The kinds of chunk a PNG file holds.
fid = fopen(file, 'r');
closer = onCleanup(@() fclose(fid));
b = fread(fid, Inf, '*uint8')';
names = {};
k = 9;                                              % after the signature
while k + 7 <= numel(b)
    names{end + 1} = char(b(k + 4:k + 7)); %#ok<AGROW>
    k = k + 12 + double(b(k:k + 3)) * [2^24; 2^16; 2^8; 1];
end
names = unique(names);
end
