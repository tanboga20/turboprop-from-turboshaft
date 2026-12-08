classdef HistoryPage < gbd.tools.Page
%HISTORYPAGE The page of the tool History (Geçmiş), design.history.
%   P = gbd.tools.design.HistoryPage(parent, ctx) is the page of design.history in
%   parent, the panel the shell gives it, with ctx the shell (GearboxDesigner), which
%   builds the page's components itself (hostPage): the table of the runs and their
%   actions.

    methods
        function P = HistoryPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.history');
            hostPage(ctx, P);
        end
    end
end
