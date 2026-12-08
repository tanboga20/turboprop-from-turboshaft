classdef ReportPage < gbd.tools.Page
%REPORTPAGE The page of the tool Report (Rapor), reports.report.
%   P = gbd.tools.reports.ReportPage(parent, ctx) is the page of reports.report in
%   parent, the panel the shell gives it, with ctx the shell (GearboxDesigner), which
%   builds the page's components itself (hostPage): the output folder, the HTML report
%   and the figures, and the message of the outputs.

    methods
        function P = ReportPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'reports.report');
            hostPage(ctx, P);
        end
    end
end
