classdef EnginePage < gbd.tools.Page
%ENGINEPAGE The page of the tool Engine and mission (Motor ve görev), design.engine.
%   P = gbd.tools.design.EnginePage(parent, ctx) is the page of design.engine in parent,
%   the panel the shell gives it, with ctx the shell (GearboxDesigner), which builds the
%   page's components itself (hostPage): the three input steps with the lists of
%   examples and of the library, Compute, the two reset buttons and the status line of
%   the run.

    methods
        function P = EnginePage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.engine');
            hostPage(ctx, P);
        end
    end
end
