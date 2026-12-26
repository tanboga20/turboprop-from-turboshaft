classdef ToolCatalogTest < matlab.unittest.TestCase
%TOOLCATALOGTEST The catalog of the shell's tools (gbd.tools.catalog): every entry in the
%   form of the contract and in menu order, the texts from the dictionary in both
%   languages, only the tools whose handle finds its function listed, and no function
%   called by its name.

    properties (Constant)
        % the tools in menu order
        IDS = {'design.engine', 'design.accessories', 'design.arch', 'design.result', 'design.materials', 'design.agb', ...
            'design.audit', 'design.failure', 'design.status', 'design.goals', 'design.view', 'design.trace', ...
            'design.validation', 'design.sensitivity', 'design.history', 'design.compare', 'design.fea', 'calc.gearpair', 'calc.planetary', ...
            'calc.bearing', 'calc.plainbearing', 'calc.shaft', 'calc.shafthub', 'calc.bolt', ...
            'calc.efficiency', 'calc.lube', 'calc.thermal', 'calc.film', 'calc.special', 'calc.noise', 'calc.blade', 'calc.fits', 'calc.gdt', 'calc.stack', ...
            'advanced.toothfea', 'advanced.carrierfea', 'advanced.housingfea', 'advanced.housingtherm', 'advanced.torsion', ...
            'cad.parts', 'cad.partedit', 'cad.mounts', 'cad.assembly', 'cad.stages', 'cad.export', 'cad.ansys', 'cad.drawings', ...
            'cad.sketch', 'cad.bom', 'cad.numbering', 'cad.link', 'cad.flow', ...
            'production.route', 'production.heat', 'production.dfm', 'production.inspection', ...
            'production.materials', 'production.cost', 'production.cutplan', 'production.sheet', ...
            'production.maintenance', ...
            'reports.report', 'reports.excel', 'reports.script', 'reports.project', 'reports.package', ...
            'help.glossary'}
    end

    methods (Test)
        function testEntriesFollowTheContract(tc)
            T = gbd.tools.catalog('All');
            tc.verifyEqual(fieldnames(T)', {'id', 'group', 'title_tr', 'title_en', 'summary_tr', ...
                'summary_en', 'keywords_tr', 'keywords_en', 'calc', 'build', 'compute'});
            tc.verifySize(T, [1 numel(tc.IDS)]);
            tc.verifyEqual(numel(unique({T.id})), numel(T), 'every id once');
            for e = T
                tc.verifyTrue(any(strcmp(e.group, {'design', 'calc', 'advanced', 'cad', 'production', 'reports', 'help'})), e.id);
                tc.verifyTrue(startsWith(e.id, [e.group '.']), e.id);
                tc.verifyTrue(xor(isempty(e.calc), isempty(e.build)), [e.id ': calc or build']);
                tc.verifyEqual(isempty(e.compute), isempty(e.calc), [e.id ': compute with calc']);
                for h = {e.calc, e.build, e.compute}
                    tc.verifyTrue(isempty(h{1}) || isa(h{1}, 'function_handle'), e.id);
                end
                if ~isempty(e.calc)
                    name = extractAfter(e.id, '.');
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
            tc.verifyEqual(T(strcmp({T.id}, 'design.trace')).title_tr, 'Hesap adımları');
            groups = {'design', 'calc', 'advanced', 'cad', 'production', 'reports', 'help'
                'Tasarım', 'Hesaplar', 'İleri analiz', 'CAD ve montaj', 'Üretim ve bakım', 'Raporlar ve proje', 'Yardım'
                'Design', 'Calculations', 'Advanced analysis', 'CAD and assembly', 'Production and maintenance', 'Reports and project', 'Help'};
            for g = groups
                tc.verifyEqual(gbd.ui.str(['group_' g{1}], 'tr'), g{2});
                tc.verifyEqual(gbd.ui.str(['group_' g{1}], 'en'), g{3});
            end
        end

        function testMenuOrderOfEveryTool(tc)
            T = gbd.tools.catalog('All');
            tc.verifyEqual({T.id}, tc.IDS);
            titles = {'Motor ve görev', 'Aksesuarlar', 'Düzen karşılaştırma', 'Tasarım sonucu', ...
                'Malzemeler', 'Aksesuar dişli kutusu', 'Tam denetim', 'Arıza analizi', 'Parçaların durumu', 'Hedefler', '3B görünüm ve hareket', ...
                'Hesap adımları', 'Doğrulama', 'Duyarlılık', 'Geçmiş', 'Neden değişti?', 'FEA sonuçları', ...
                'Dişli çifti', 'Planet kademesi', ...
                'Rulman ömrü ve seçici', 'Kaymalı yatak', 'Mil', 'Mil–göbek bağlantıları', ...
                'Cıvatalı bağlantı ve sıkma torku', 'Verim ve ısı', 'Yağlama sistemi', 'Sıcaklık ve genleşme', ...
                'Yağ filmi ve yenme', 'Özel durumlar', 'Gürültü', 'Pervane palı', 'ISO geçmeleri', ...
                'Geometrik toleranslar', 'Tolerans yığılması', 'Diş dibi gerilmesi (FEA)', ...
                'Planet taşıyıcı (FEA)', 'Gövde (FEA)', 'Gövdenin ısıl şekil değiştirmesi', 'Burulma dinamiği', ...
                'Parça modelleri', 'Parça düzenleyici', 'Gövde ve planetler', 'Montaj', ...
                'Montaj aşamaları', 'Aktarım', 'ANSYS paketi', 'Teknik resimler', 'Çizim çalışma alanı', 'Parça listesi (BOM)', ...
                'Parça numaralandırma', 'Bağlantı ve doğrulama', 'Pervane akışı', 'Üretim rotası', 'Isıl işlem', ...
                'İmalat uygunluğu', 'Muayene planı', 'Malzeme kataloğu', 'Maliyet ve süre', ...
                'Çubuk kesim planı', 'Üretim föyü', 'Bakım planı', 'Rapor', 'Excel çalışma kitabı', 'MATLAB betiği', ...
                'Proje', 'Üretim paketi oluştur', 'Sözlük'};
            tc.verifyEqual({T.title_tr}, titles);
            tc.verifyEqual({T.title_en}, {'Engine and mission', 'Accessories', 'Arrangement comparison', ...
                'Design result', 'Materials', 'Accessory gearbox', 'Full check', 'Failure analysis', 'Status of the parts', 'Goals', ...
                '3D view and motion', 'Calculation steps', 'Validation', 'Sensitivity', 'History', 'Why did it change?', ...
                'FEA results', 'Gear pair', ...
                'Planetary stage', 'Bearing life and selector', 'Plain bearing', 'Shaft', 'Shaft–hub connections', ...
                'Bolted joint and tightening torque', 'Efficiency and heat', 'Lubrication system', 'Temperature and expansion', ...
                'Oil film and scuffing', 'Special cases', 'Noise', 'Propeller blade', 'ISO fits', ...
                'Geometric tolerances', 'Tolerance stack-up', 'Tooth root stress (FEA)', ...
                'Planet carrier (FEA)', 'Housing (FEA)', 'Thermal deformation of the housing', 'Torsional dynamics', ...
                'Part models', 'Part editor', 'Housing and planets', 'Assembly', ...
                'Assembly stages', 'Export', 'ANSYS package', 'Drawings', 'Drawing workspace', 'Parts list (BOM)', ...
                'Part numbering', 'Connection and check', 'Flow round the propeller', 'Manufacturing route', ...
                'Heat treatment', 'Manufacturability', 'Inspection plan', 'Material catalogue', 'Cost and time', ...
                'Bar cutting plan', 'Production sheet', 'Maintenance plan', 'Report', 'Excel workbook', 'MATLAB script', ...
                'Project', 'Create production package', 'Glossary'});
            % the handles of the design, CAD, production and report pages
            builds = {T(~cellfun(@isempty, {T.build})).build};
            tc.verifyEqual(cellfun(@func2str, builds, 'UniformOutput', false), {'gbd.tools.design.EnginePage', ...
                'gbd.tools.design.AccessoriesPage', ...
                'gbd.tools.design.ArchPage', 'gbd.tools.design.ResultPage', 'gbd.tools.design.MaterialsPage', 'gbd.tools.design.AgbPage', ...
                'gbd.tools.design.AuditPage', 'gbd.tools.design.FailurePage', 'gbd.tools.design.StatusPage', 'gbd.tools.design.GoalsPage', 'gbd.tools.design.ViewPage', ...
                'gbd.tools.design.TracePage', 'gbd.tools.design.ValidationPage', ...
                'gbd.tools.design.SensitivityPage', 'gbd.tools.design.HistoryPage', ...
                'gbd.tools.design.ComparePage', ...
                'gbd.tools.design.FeaPage', 'gbd.tools.cad.PartsPage', 'gbd.tools.cad.EditPage', 'gbd.tools.cad.MountPage', ...
                'gbd.tools.cad.AssemblyPage', 'gbd.tools.cad.StagesPage', 'gbd.tools.cad.ExportPage', 'gbd.tools.cad.AnsysPage', ...
                'gbd.tools.cad.DrawingsPage', 'gbd.tools.cad.SketchPage', 'gbd.tools.cad.BomPage', ...
                'gbd.tools.cad.NumberingPage', 'gbd.tools.cad.LinkPage', 'gbd.tools.cad.FlowPage', 'gbd.tools.production.RoutePage', ...
                'gbd.tools.production.DfmPage', 'gbd.tools.production.InspectionPage', ...
                'gbd.tools.production.MaterialsPage', 'gbd.tools.production.CostPage', ...
                'gbd.tools.production.SheetPage', 'gbd.tools.production.MaintenancePage', ...
                'gbd.tools.reports.ReportPage', ...
                'gbd.tools.reports.ExcelPage', 'gbd.tools.reports.ScriptPage', ...
                'gbd.tools.reports.ProjectPage', 'gbd.tools.reports.PackagePage', ...
                'gbd.tools.help.GlossaryPage'});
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

        function testAccessoryToolsAppearWithTheirClass(tc)
            % the accessory list follows the engine, the accessory gearbox the design result;
            % each is listed once the class of its page is on the path
            ids = {'design.accessories', 'design.agb'};
            classes = {'AccessoriesPage', 'AgbPage'};
            T = gbd.tools.catalog();
            for k = 1:2
                tc.verifyEqual(any(strcmp({T.id}, ids{k})), ...
                    ~isempty(which(['gbd.tools.design.' classes{k}])), ids{k});
            end
            root = tempname;
            tc.addTeardown(@() rmdir(root, 's'));
            folder = fullfile(root, '+gbd', '+tools', '+design');
            mkdir(folder);
            for c = classes
                writeLines(fullfile(folder, [c{1} '.m']), {['classdef ' c{1}], 'end'});
            end
            addpath(root);
            tc.addTeardown(@() refresh(root));
            clear functions %#ok<CLFUNC>      % the catalog is kept for the session
            T = gbd.tools.catalog();
            at = @(id) find(strcmp({T.id}, id));
            tc.verifyEqual(at('design.accessories'), at('design.engine') + 1);
            tc.verifyEqual(at('design.agb'), at('design.materials') + 1);
            tc.verifyEqual({T([at('design.accessories'), at('design.agb')]).title_tr}, ...
                {'Aksesuarlar', 'Aksesuar dişli kutusu'});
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
