classdef TracePage < gbd.tools.Page
%TRACEPAGE The page of the tool Calculation trace (Hesap izi), design.trace.
%   P = gbd.tools.design.TracePage(parent, ctx) is the page of design.trace in parent,
%   the panel the shell gives it, with ctx the shell (GearboxDesigner), which builds the
%   page's components itself (hostPage): the tree of the trace entries and the entry
%   selected in it.

    methods
        function P = TracePage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.trace');
            hostPage(ctx, P);
        end
    end
end
