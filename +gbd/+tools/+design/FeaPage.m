classdef FeaPage < gbd.tools.Page
%FEAPAGE The page of the tool FEA (T700), design.fea.
%   P = gbd.tools.design.FeaPage(parent, ctx) is the page of design.fea in parent, the
%   panel the shell gives it, with ctx the shell (GearboxDesigner), which builds the
%   page's components itself (hostPage): the audited finite-element results of the T700
%   study.

    methods
        function P = FeaPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.fea');
            hostPage(ctx, P);
        end
    end
end
