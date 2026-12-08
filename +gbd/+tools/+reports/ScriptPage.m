classdef ScriptPage < gbd.tools.Page
%SCRIPTPAGE The page of the tool MATLAB script (MATLAB betiği), reports.script.
%   P = gbd.tools.reports.ScriptPage(parent, ctx) is the page of reports.script in
%   parent, the panel the shell gives it, with ctx the shell (GearboxDesigner), which
%   builds the page's components itself (hostPage): the output folder, the MATLAB script
%   and the message of the outputs.

    methods
        function P = ScriptPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'reports.script');
            hostPage(ctx, P);
        end
    end
end
