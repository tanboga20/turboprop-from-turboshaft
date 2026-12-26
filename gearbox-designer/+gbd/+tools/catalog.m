function T = catalog(scope)
%CATALOG The tools of the shell, in menu order.
%   T = gbd.tools.catalog()        the tools whose page can be built
%   T = gbd.tools.catalog('All')   every tool, as listed (for the tests)
%
%   T is a 1xN struct array, one entry per tool, with the fields
%     id          'design.engine', 'calc.gearpair', ...: '<group>.<name>'
%     group       'design', 'calc', 'advanced', 'cad', 'production', 'reports' or 'help'
%     title_tr, title_en       the menu text
%     summary_tr, summary_en   one line: the menu tooltip and the search result
%     keywords_tr, keywords_en cellstr of the words the Ctrl+K search also matches
%     calc        a fixed handle to the spec of a calculator package, whose page the
%                 shell draws as the standard tool page (gbd.tools.CalcPage); [] otherwise
%     build       a fixed handle to the class of a page of its own, built as
%                 build(parent, ctx); [] for a calculator
%     compute     the calculator package's compute, a fixed handle; [] for a page of its
%                 own
%   Exactly one of calc and build is a handle. The texts come from the dictionary, rows
%   tool_<group>_<name>_title, _summary and _keywords (the keywords separated by
%   commas); the group titles are the rows group_<group>. The calculators are the tools of
%   the groups calc and advanced (the optional analyses of a finished design by a second
%   method) and those of the group production with the standard page; each is the package
%   gbd.calc.<name>.
%   Every handle is written here as it is, so the dependency analysis of the compiled
%   app finds each function; none is made from a name. A tool is listed when the
%   function of its handle exists on the path (the calculator's spec, the page's class),
%   so the tools of later versions are listed here once and appear as they arrive. The
%   catalog is built once and kept for the MATLAB session ('clear functions' builds it
%   again).

persistent every listed
if isempty(every)
    every = entries();
    listed = every(arrayfun(@exists, every));
end
if nargin > 0 && strcmp(scope, 'All')
    T = every;
else
    T = listed;
end
end

function T = entries()
% Every tool in menu order with its fixed handles.
E = {
    'design.engine',     [], @gbd.tools.design.EnginePage,      []
    'design.accessories', [], @gbd.tools.design.AccessoriesPage, []
    'design.arch',       [], @gbd.tools.design.ArchPage,        []
    'design.result',     [], @gbd.tools.design.ResultPage,      []
    'design.materials',  [], @gbd.tools.design.MaterialsPage,   []
    'design.agb',        [], @gbd.tools.design.AgbPage,         []
    'design.audit',      [], @gbd.tools.design.AuditPage,       []
    'design.failure',    [], @gbd.tools.design.FailurePage,     []
    'design.status',     [], @gbd.tools.design.StatusPage,      []
    'design.goals',      [], @gbd.tools.design.GoalsPage,       []
    'design.view',       [], @gbd.tools.design.ViewPage,        []
    'design.trace',      [], @gbd.tools.design.TracePage,       []
    'design.validation', [], @gbd.tools.design.ValidationPage,  []
    'design.sensitivity', [], @gbd.tools.design.SensitivityPage, []
    'design.history',    [], @gbd.tools.design.HistoryPage,     []
    'design.compare',    [], @gbd.tools.design.ComparePage,     []
    'design.fea',        [], @gbd.tools.design.FeaPage,         []
    'calc.gearpair',     @gbd.calc.gearpair.spec,     [], @gbd.calc.gearpair.compute
    'calc.planetary',    @gbd.calc.planetary.spec,    [], @gbd.calc.planetary.compute
    'calc.bearing',      @gbd.calc.bearing.spec,      [], @gbd.calc.bearing.compute
    'calc.plainbearing', @gbd.calc.plainbearing.spec, [], @gbd.calc.plainbearing.compute
    'calc.shaft',        @gbd.calc.shaft.spec,        [], @gbd.calc.shaft.compute
    'calc.shafthub',     @gbd.calc.shafthub.spec,     [], @gbd.calc.shafthub.compute
    'calc.bolt',         @gbd.calc.bolt.spec,         [], @gbd.calc.bolt.compute
    'calc.efficiency',   @gbd.calc.efficiency.spec,   [], @gbd.calc.efficiency.compute
    'calc.lube',         @gbd.calc.lube.spec,         [], @gbd.calc.lube.compute
    'calc.thermal',      @gbd.calc.thermal.spec,      [], @gbd.calc.thermal.compute
    'calc.film',         @gbd.calc.film.spec,         [], @gbd.calc.film.compute
    'calc.special',      @gbd.calc.special.spec,      [], @gbd.calc.special.compute
    'calc.noise',        @gbd.calc.noise.spec,        [], @gbd.calc.noise.compute
    'calc.blade',        @gbd.calc.blade.spec,        [], @gbd.calc.blade.compute
    'calc.fits',         @gbd.calc.fits.spec,         [], @gbd.calc.fits.compute
    'calc.gdt',          @gbd.calc.gdt.spec,          [], @gbd.calc.gdt.compute
    'calc.stack',        @gbd.calc.stack.spec,        [], @gbd.calc.stack.compute
    'advanced.toothfea',   @gbd.calc.toothfea.spec,   [], @gbd.calc.toothfea.compute
    'advanced.carrierfea', @gbd.calc.carrierfea.spec, [], @gbd.calc.carrierfea.compute
    'advanced.housingfea', @gbd.calc.housingfea.spec, [], @gbd.calc.housingfea.compute
    'advanced.housingtherm', @gbd.calc.housingtherm.spec, [], @gbd.calc.housingtherm.compute
    'advanced.torsion',    @gbd.calc.torsion.spec,    [], @gbd.calc.torsion.compute
    'cad.parts',         [], @gbd.tools.cad.PartsPage,          []
    'cad.partedit',      [], @gbd.tools.cad.EditPage,           []
    'cad.mounts',        [], @gbd.tools.cad.MountPage,          []
    'cad.assembly',      [], @gbd.tools.cad.AssemblyPage,       []
    'cad.stages',        [], @gbd.tools.cad.StagesPage,         []
    'cad.export',        [], @gbd.tools.cad.ExportPage,         []
    'cad.ansys',         [], @gbd.tools.cad.AnsysPage,          []
    'cad.drawings',      [], @gbd.tools.cad.DrawingsPage,       []
    'cad.sketch',        [], @gbd.tools.cad.SketchPage,         []
    'cad.bom',           [], @gbd.tools.cad.BomPage,            []
    'cad.numbering',     [], @gbd.tools.cad.NumberingPage,      []
    'cad.link',          [], @gbd.tools.cad.LinkPage,           []
    'cad.flow',          [], @gbd.tools.cad.FlowPage,           []
    'production.route',      [], @gbd.tools.production.RoutePage,      []
    'production.heat',       @gbd.calc.heat.spec,     [], @gbd.calc.heat.compute
    'production.dfm',        [], @gbd.tools.production.DfmPage,        []
    'production.inspection', [], @gbd.tools.production.InspectionPage, []
    'production.materials',  [], @gbd.tools.production.MaterialsPage,  []
    'production.cost',       [], @gbd.tools.production.CostPage,       []
    'production.cutplan',    @gbd.calc.cutplan.spec,  [], @gbd.calc.cutplan.compute
    'production.sheet',      [], @gbd.tools.production.SheetPage,      []
    'production.maintenance', [], @gbd.tools.production.MaintenancePage, []
    'reports.report',    [], @gbd.tools.reports.ReportPage,     []
    'reports.excel',     [], @gbd.tools.reports.ExcelPage,      []
    'reports.script',    [], @gbd.tools.reports.ScriptPage,     []
    'reports.project',   [], @gbd.tools.reports.ProjectPage,    []
    'reports.package',   [], @gbd.tools.reports.PackagePage,    []
    'help.glossary',     [], @gbd.tools.help.GlossaryPage,      []
    };
D = struct('tr', gbd.ui.str('tr'), 'en', gbd.ui.str('en'));
T = struct('id', {}, 'group', {}, 'title_tr', {}, 'title_en', {}, 'summary_tr', {}, ...
    'summary_en', {}, 'keywords_tr', {}, 'keywords_en', {}, 'calc', {}, 'build', {}, 'compute', {});
for k = 1:size(E, 1)
    id = E{k, 1};
    group = extractBefore(id, '.');
    key = ['tool_' strrep(id, '.', '_')];
    T(k).id = id;
    T(k).group = group;
    for lang = {'tr', 'en'}
        L = D.(lang{1});
        T(k).(['title_' lang{1}]) = L.([key '_title']);
        T(k).(['summary_' lang{1}]) = L.([key '_summary']);
        T(k).(['keywords_' lang{1}]) = strtrim(strsplit(L.([key '_keywords']), ','));
    end
    [T(k).calc, T(k).build, T(k).compute] = E{k, 2:4};
end
end

function tf = exists(e)
% Whether the function of the entry's handle is on the path.
h = e.calc;
if isempty(h)
    h = e.build;
end
tf = ~isempty(which(func2str(h)));
end
