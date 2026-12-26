function S = steps()
%STEPS The steps of the library run, each registered in one row of one table.
%   S = gbd.accept.steps() is a 1xK struct array in the order the steps are run
%   (gbd.accept.run), with the fields
%     id        name of the step, as 'cad.plan'
%     title_tr, title_en   its name for a reader: the row accept_step_<id with '_' for '.'>
%               of data/strings/accept.csv; for a calculator the title of its tool
%     needs     ids of steps before it whose value it cannot do without, a cellstr
%     uses      functions of the app it calls, a cell of handles. While the app does not
%               have one of them the step is 'skipped'
%     run       r = f(C), r of gbd.accept.outcome; [] for a tool that is still to come: the
%               step is then 'skipped' too. An error it raises is its result
%   C has the fields
%     engine    id of the engine
%     reg       its inputs, a gbd.params.Registry (a copy of the design's own)
%     got       the values of the steps before, by id with '_' for '.': C.got.design is the
%               gbd.run result. One that is not among the needs may be missing
%     folder    an existing folder for the files of this design
%     lang      language of the files, 'tr' or 'en'
%     missing, failure   what the inputs lack, and the error of reading them
%
%   A new tool joins with one row here and its title in the dictionary. A calculator joins by
%   itself: every one of gbd.tools.catalog has a step under its id there, whose value is the
%   list of its calculations (entry, label_tr, label_en, in, out). A calculator that is only
%   announced here gives its row up to the one of the catalog.

C = calculators();
E = [{
    'design',            {'inputs'},       {@gbd.size.run},                    @designStep
    'design.warnings',   {'design'},       {@gbd.report.designWarnings},       @warningsStep
    }; C; {
    'cad.plan',          {'design'},       {@gbd.cad.partPlan},                @planStep
    'cad.bom',           {'cad.plan'},     {@gbd.cad.writeBom},                @bomStep
    'cad.dxf',           {'cad.plan'},     {@gbd.cad.toothDxf},                @dxfStep
    'cad.oil',           {'cad.plan'},     {@gbd.cad.oil.system},              @oilStep
    'cad.assembly',      {'cad.plan'},     {@gbd.cad.assemblyPlan},            @assemblyStep
    'cad.scripts',       {'cad.plan'},     {@gbd.cad.writeJob},                @scriptsStep
    'cad.drawings',      {'cad.plan'},     {@gbd.cad.drawingPlan},             @drawingsStep
    'production.blanks', {'cad.plan'},     {@gbd.prod.blank},                  @blanksStep
    'production.plan',   {'cad.plan'},     {@gbd.prod.plan},                   @productionStep
    'maintenance',       {'design'},       {@gbd.maint.plan},                  @maintenanceStep
    'report.calcs',      {'design'},       {@gbd.report.calcHtml},             @calcReportsStep
    'report.design',     {'design'},       {@gbd.report.writeHtml},            @designReportStep
    'report.figures',    {'design'},       {@gbd.report.figures},              @figuresStep
    'report.excel',      {'design'},       {@gbd.report.writeWorkbook},        @workbookStep
    'report.data',       {'design'},       {@gbd.report.writeData, @gbd.report.readData}, @dataStep
    'report.script',     {'design'},       {@gbd.report.writeScript},          @scriptStep
    'report.project',    {'design'},       {@gbd.project.write},               @projectStep
    'report.package',    {'design'},       {@gbd.prod.writePackage},           @packageStep
    'change.power',      {'design'},       {@gbd.size.run},                    @(C) changeStep(C, {'P_TO_kW', 'P_MC_kW'}, 1.10)
    'change.speed',      {'design'},       {@gbd.size.run},                    @(C) changeStep(C, {'n_prop_rpm'}, 0.95)
    'explain.power',     {'change.power'}, {@gbd.diff.compare, @gbd.diff.chain}, @(C) explainStep(C, 'change_power')
    'explain.speed',     {'change.speed'}, {@gbd.diff.compare, @gbd.diff.chain}, @(C) explainStep(C, 'change_speed')
    'design.sensitivity', {'design'},      {@gbd.sens.run},                    @sensitivityStep
    }];
S = struct('id', E(:, 1), 'title_tr', '', 'title_en', '', 'needs', E(:, 2), 'uses', E(:, 3), 'run', E(:, 4));
tools = gbd.tools.catalog('All');
for k = 1:numel(S)
    t = tools(strcmp({tools.id}, S(k).id) & ~cellfun(@isempty, {tools.compute}));
    if isempty(t)
        title = gbd.calc.shared.say(['accept_step_' strrep(S(k).id, '.', '_')]);
        [S(k).title_tr, S(k).title_en] = deal(title{:});
    else
        [S(k).title_tr, S(k).title_en] = deal(t.title_tr, t.title_en);
    end
end
S = reshape(S, 1, []);
end

function C = calculators()
% The rows of the calculators: those of the catalog in menu order, then the announced ones
% it does not have yet.
announced = {
    'calc.thermal',          @gbd.calc.thermal.spec
    'advanced.toothfea',     @gbd.calc.toothfea.spec
    'advanced.carrierfea',   @gbd.calc.carrierfea.spec
    'advanced.torsion',      @gbd.calc.torsion.spec
    'advanced.housingfea',   @gbd.calc.housingfea.spec
    'advanced.housingtherm', @gbd.calc.housingtherm.spec
    };
C = cell(0, 4);
for e = gbd.tools.catalog('All')
    if ~isempty(e.compute)
        C(end + 1, :) = {e.id, {'design'}, {e.calc, e.compute}, @(C) calcStep(C, e)}; %#ok<AGROW>
    end
end
for k = 1:size(announced, 1)
    if ~any(strcmp(C(:, 1), announced{k, 1}))
        C(end + 1, :) = {announced{k, 1}, {'design'}, announced(k, 2), []}; %#ok<AGROW>
    end
end
end
