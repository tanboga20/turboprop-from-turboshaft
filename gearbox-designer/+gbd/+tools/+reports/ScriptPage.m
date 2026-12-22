classdef ScriptPage < gbd.tools.reports.ReportPage
%SCRIPTPAGE The page of the tool MATLAB script (MATLAB betiği), reports.script.
%   P = gbd.tools.reports.ScriptPage(parent, ctx) is the page of reports.script in
%   parent, the panel the shell gives it, with ctx the shell (GearboxDesigner): the
%   output page of gbd.tools.reports.ReportPage with one output, the MATLAB script
%   (gearbox_design.m, in Turkish), its folder and message those the output pages share.

    methods
        function P = ScriptPage(parent, ctx)
            P@gbd.tools.reports.ReportPage(parent, ctx, 'reports.script', {'script'});
        end
    end
end
