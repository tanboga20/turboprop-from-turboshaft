classdef ArchPage < gbd.tools.Page
%ARCHPAGE The page of the tool Architecture comparison (Mimari karşılaştırma), design.arch.
%   P = gbd.tools.design.ArchPage(parent, ctx) is the page of design.arch in parent, the
%   panel the shell gives it, with ctx the shell (GearboxDesigner), which builds the
%   page's components itself (hostPage): the comparison of the architectures of the run
%   (gbd.ui.architectureView).

    methods
        function P = ArchPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.arch');
            hostPage(ctx, P);
        end
    end
end
