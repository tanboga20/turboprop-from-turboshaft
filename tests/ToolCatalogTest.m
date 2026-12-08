classdef ToolCatalogTest < matlab.unittest.TestCase
%TOOLCATALOGTEST The catalog of the shell's tools (gbd.tools.catalog): every entry in the
%   form of the contract and in menu order, the texts from the dictionary in both
%   languages, only the tools whose handle finds its function listed, and no function
%   called by its name.

    properties (Constant)
        % the tools in menu order
        IDS = {'design.engine', 'design.arch', 'design.result', 'design.view', 'design.trace', ...
            'design.validation', 'design.history', 'design.fea', 'calc.gearpair', 'calc.planetary', ...
            'calc.bearing', 'calc.plainbearing', 'calc.shaft', 'calc.shafthub', 'calc.bolt', ...
            'reports.report', 'reports.excel', 'reports.script', 'reports.project'}
    end

    methods (Test)
        function testEntriesFollowTheContract(tc)
            T = gbd.tools.catalog('All');
            tc.verifyEqual(fieldnames(T)', {'id', 'group', 'title_tr', 'title_en', 'summary_tr', ...
                'summary_en', 'keywords_tr', 'keywords_en', 'calc', 'build', 'compute'});
            tc.verifySize(T, [1 numel(tc.IDS)]);
            tc.verifyEqual(numel(unique({T.id})), numel(T), 'every id once');
            for e = T
                tc.verifyTrue(any(strcmp(e.group, {'design', 'calc', 'cad', 'production', 'reports'})), e.id);
                tc.verifyTrue(startsWith(e.id, [e.group '.']), e.id);
                tc.verifyTrue(xor(isempty(e.calc), isempty(e.build)), [e.id ': calc or build']);
                tc.verifyEqual(isempty(e.compute), isempty(e.calc), [e.id ': compute with calc']);
                for h = {e.calc, e.build, e.compute}
                    tc.verifyTrue(isempty(h{1}) || isa(h{1}, 'function_handle'), e.id);
                end
                if ~isempty(e.calc)
                    name = e.id(numel('calc.') + 1:end);
                    tc.verifyEqual(func2str(e.calc), ['gbd.calc.' name '.spec'], e.id);
                    tc.verifyEqual(func2str(e.compute), ['gbd.calc.' name '.compute'], e.id);
                end
                for f = {'title_tr', 'title_en', 'summary_tr', 'summary_en'}
                    s = e.(f{1});
                    tc.verifyTrue(ischar(s) && ~isempty(strtrim(s)), [e.id ' ' f{1}]);
                    tc.verifyFalse(contains(s, '_'), [e.id ' ' f{1}]);
                    tc.verifyFalse(contains(s, newline), [e.id ' ' f{1} ': one line']);
                end
                for f = {'keywords_tr', 'keywords_en'}
                    k = e.(f{1});
                    tc.verifyTrue(iscellstr(k) && ~isempty(k), [e.id ' ' f{1}]); %#ok<ISCLSTR>
                    tc.verifyTrue(all(strlength(strtrim(k)) > 0 & strlength(k) == strlength(strtrim(k))), ...
                        [e.id ' ' f{1}]);
                end
                tc.verifyEmpty(regexp(e.title_en, '[ığşçöüİĞŞÇÖÜ]', 'once'), e.id);
                tc.verifyEmpty(regexp(e.summary_en, '[ığşçöüİĞŞÇÖÜ]', 'once'), e.id);
            end
            % the texts are the dictionary's; the group titles are rows of it too
            e = T(strcmp({T.id}, 'calc.gearpair'));
            tc.verifyEqual({e.title_tr, e.title_en}, {'Dişli çifti', 'Gear pair'});
            tc.verifyEqual(e.summary_en, gbd.ui.str('tool_calc_gearpair_summary', 'en'));
            tc.verifyTrue(all(ismember({'ISO 6336', 'dişli'}, e.keywords_tr)));
            tc.verifyEqual(T(strcmp({T.id}, 'design.trace')).title_tr, 'Hesap izi');
            groups = {'design', 'calc', 'cad', 'production', 'reports'
                'Tasarım', 'Hesaplar', 'CAD ve montaj', 'Üretim', 'Raporlar ve proje'
                'Design', 'Calculations', 'CAD and assembly', 'Production', 'Reports and project'};
            for g = groups
                tc.verifyEqual(gbd.ui.str(['group_' g{1}], 'tr'), g{2});
                tc.verifyEqual(gbd.ui.str(['group_' g{1}], 'en'), g{3});
            end
        end

        function testMenuOrderOfEveryTool(tc)
            T = gbd.tools.catalog('All');
            tc.verifyEqual({T.id}, tc.IDS);
            titles = {'Motor ve görev', 'Mimari karşılaştırma', 'Tasarım sonucu', '3B görünüm ve hareket', ...
                'Hesap izi', 'Doğrulama', 'Geçmiş', 'FEA (T700)', 'Dişli çifti', 'Planet kademesi', ...
                'Rulman ömrü ve seçici', 'Kaymalı yatak', 'Mil', 'Mil–göbek bağlantıları', ...
                'Cıvatalı bağlantı ve sıkma torku', 'Rapor', 'Excel çalışma kitabı', 'MATLAB betiği', 'Proje'};
            tc.verifyEqual({T.title_tr}, titles);
            tc.verifyEqual({T.title_en}, {'Engine and mission', 'Architecture comparison', 'Design result', ...
                '3D view and motion', 'Calculation trace', 'Validation', 'History', 'FEA (T700)', 'Gear pair', ...
                'Planetary stage', 'Bearing life and selector', 'Plain bearing', 'Shaft', 'Shaft–hub connections', ...
                'Bolted joint and tightening torque', 'Report', 'Excel workbook', 'MATLAB script', 'Project'});
            % the handles of the design and report pages
            builds = {T(~cellfun(@isempty, {T.build})).build};
            tc.verifyEqual(cellfun(@func2str, builds, 'UniformOutput', false), {'gbd.tools.design.EnginePage', ...
                'gbd.tools.design.ArchPage', 'gbd.tools.design.ResultPage', 'gbd.tools.design.ViewPage', ...
                'gbd.tools.design.TracePage', 'gbd.tools.design.ValidationPage', 'gbd.tools.design.HistoryPage', ...
                'gbd.tools.design.FeaPage', 'gbd.tools.reports.ReportPage', 'gbd.tools.reports.ExcelPage', ...
                'gbd.tools.reports.ScriptPage', 'gbd.tools.reports.ProjectPage'});
        end

        function testOnlyToolsThatExistAreListed(tc)
            % catalog() lists the entries of catalog('All') whose handle finds its
            % function (calc: the package's spec, build: the page class), in their order
            tc.verifyEqual(gbd.tools.catalog(), existing(gbd.tools.catalog('All')));
            % two calculators placed on the path appear, in menu order
            root = tempname;
            tc.addTeardown(@() rmdir(root, 's'));
            for name = {'bolt', 'gearpair'}
                folder = fullfile(root, '+gbd', '+calc', ['+' name{1}]);
                mkdir(folder);
                writeLines(fullfile(folder, 'spec.m'), {'function S = spec()', 'S = struct();', 'end'});
            end
            addpath(root);
            tc.addTeardown(@() refresh(root));
            clear functions %#ok<CLFUNC>      % the catalog is kept for the session
            T = gbd.tools.catalog();
            tc.verifyEqual(T, existing(gbd.tools.catalog('All')));
            ids = {T.id};
            tc.verifyTrue(all(ismember({'calc.gearpair', 'calc.bolt'}, ids)));
            tc.verifyLessThan(find(strcmp(ids, 'calc.gearpair')), find(strcmp(ids, 'calc.bolt')));
        end

        function testNoHandleByName(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            for f = {'catalog.m', 'CalcPage.m', 'Page.m'}
                src = fileread(fullfile(root, '+gbd', '+tools', f{1}));
                tc.verifyEmpty(regexp(src, '\<(str2func|feval|eval)\>', 'match', 'once'), f{1});
            end
        end
    end
end

function T = existing(T)
% The entries of T whose handle finds its function.
keep = false(size(T));
for k = 1:numel(T)
    h = T(k).calc;
    if isempty(h)
        h = T(k).build;
    end
    keep(k) = ~isempty(which(func2str(h)));
end
T = T(keep);
end

function writeLines(file, lines)
fid = fopen(file, 'w');
fprintf(fid, '%s\n', lines{:});
fclose(fid);
end

function refresh(root)
% The temporary folder off the path, the catalog read again.
rmpath(root);
clear functions %#ok<CLFUNC>
end
