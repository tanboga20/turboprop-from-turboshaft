classdef ViewPage < gbd.tools.Page
%VIEWPAGE The page of the tool 3D view and motion (3B görünüm ve hareket), design.view.
%   P = gbd.tools.design.ViewPage(parent, ctx) is the page of design.view in parent, the
%   panel the shell gives it, with ctx the shell (GearboxDesigner), which builds the
%   page's components itself (hostPage): the 3-D view of the selected design with its
%   mouse control.

    methods
        function P = ViewPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.view');
            hostPage(ctx, P);
        end
    end
end
