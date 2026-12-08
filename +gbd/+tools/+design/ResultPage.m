classdef ResultPage < gbd.tools.Page
%RESULTPAGE The page of the tool Design result (Tasarım sonucu), design.result.
%   P = gbd.tools.design.ResultPage(parent, ctx) is the page of design.result in parent,
%   the panel the shell gives it, with ctx the shell (GearboxDesigner), which builds the
%   page's components itself (hostPage): the card of the selected design and the table
%   of the selected design of each group.

    methods
        function P = ResultPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.result');
            hostPage(ctx, P);
        end
    end
end
