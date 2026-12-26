classdef PageReportTest < matlab.unittest.TestCase
%PAGEREPORTTEST The buttons Report (PDF), Excel and CSV beside the title of every page.
%   The window is hidden; its run is a stand-in that gives the design case of M4
%   (designCase), its printer and its file questions are stand-ins too.

    properties
        App
        Folder
    end

    methods (TestMethodSetup)
        function open(tc)
            tc.Folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            tc.App = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, tc.App);
            tc.App.RunFcn = @withDesign;
            enterStudy(tc.App);
        end
    end

    methods (Test)
        function testEveryToolHasTheThreeButtons(tc)
            % on each tool of the menu the three buttons work or say why not
            app = tc.App;
            compute(app);
            n = 0;
            for g = {'design', 'calc', 'advanced', 'cad', 'production', 'reports'}
                for id = toolIds(app, g{1})
                    openTool(app, id{1});
                    why = exportWhy(toolPage(app, id{1}));
                    for k = {'pdf', 'excel', 'csv'}
                        b = app.ExportButtons.(k{1});
                        tc.verifyEqual(logical(b.Enable), isempty(why), [id{1} ' ' k{1}]);
                        key = why;
                        if isempty(why)
                            key = ['page_export_tip_' k{1}];
                        end
                        tc.verifyEqual(b.Tooltip, gbd.ui.str(key, 'tr'), [id{1} ' ' k{1}]);
                    end
                    n = n + isempty(why);
                end
            end
            tc.verifyGreaterThanOrEqual(n, 9);
        end

        function testButtonsFollowThePage(tc)
            % a calculator: off before a result, on after it, off again when it is stale; the
            % file written opens from the status bar
            app = tc.App;
            openTool(app, 'calc.bolt');
            P = toolPage(app, 'calc.bolt');
            tc.verifyEqual(app.ExportButtons.pdf.Tooltip, gbd.ui.str('export_need_compute', 'tr'));
            compute(P);
            tc.verifyTrue(logical(app.ExportButtons.pdf.Enable));
            app.PdfFcn = @writtenPdf;
            opened = containers.Map({'files'}, {{}});
            app.OpenFcn = @(f) note(opened, f);
            file = fullfile(tc.Folder, 'cıvata.pdf');
            r = exportPage(app, 'pdf', file);
            tc.verifyTrue(r.ok);
            tc.verifyTrue(isfile(file));
            tc.verifyEqual(r.text('tr'), sprintf(gbd.ui.str('export_written', 'tr'), file));
            app.StatusSlots.written.ButtonPushedFcn([], []);
            app.StatusSlots.writtenFolder.ButtonPushedFcn([], []);
            tc.verifyEqual(opened('files'), {file, tc.Folder});
            r = exportPage(app, 'excel', fullfile(tc.Folder, 'cıvata.xlsx'));
            tc.verifyTrue(r.ok);
            r = exportPage(app, 'csv', tc.Folder);
            tc.verifyTrue(r.ok);
            tc.verifyNotEmpty(dir(fullfile(r.file, '*.csv')));
            setInput(P, 'muG', '0,15');
            tc.verifyFalse(logical(app.ExportButtons.pdf.Enable));
            tc.verifyEqual(app.ExportButtons.pdf.Tooltip, gbd.ui.str('export_need_fresh', 'tr'));
            openTool(app, 'design.engine');
            tc.verifyTrue(logical(app.ExportButtons.pdf.Enable));
        end

        function testWithoutEdge(tc)
            app = tc.App;
            openTool(app, 'design.engine');
            app.PdfFcn = @(html, pdf) deal(false, 'no_edge');
            r = exportPage(app, 'pdf', fullfile(tc.Folder, 'girdi.pdf'));
            tc.verifyFalse(r.ok);
            file = fullfile(tc.Folder, 'girdi.html');
            tc.verifyEqual(r.file, file);
            tc.verifyTrue(isfile(file));
            tc.verifyEqual(r.text('en'), sprintf(gbd.ui.str('export_pdf_no_edge', 'en'), file));
        end

        function testRelabel(tc)
            app = tc.App;
            openTool(app, 'design.engine');
            exportPage(app, 'excel', fullfile(tc.Folder, 'girdi.xlsx'));
            setLanguage(app, 'en');
            tc.verifyEqual(app.ExportButtons.pdf.Text, gbd.ui.str('page_export_pdf', 'en'));
            tc.verifyEqual(app.ExportButtons.csv.Tooltip, gbd.ui.str('page_export_tip_csv', 'en'));
            tc.verifyEqual(app.StatusSlots.written.Text, gbd.ui.str('page_export_open', 'en'));
        end
    end
end

function res = withDesign(reg)
% The design case of M4 as the run of the inputs of the window.
res = designCase('M4');
res.revision = revision(reg);
end

function note(seen, f)
seen('files') = [seen('files'), {f}];
end

function [ok, why] = writtenPdf(~, pdf)
gbd.io.writeAtomic(pdf, '%PDF-1.4');
[ok, why] = deal(true, '');
end
