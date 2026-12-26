function [page, text] = actions(id)
%ACTIONS What to press to bring a step up to date.
%   [page, text] = gbd.status.actions(id): the page that does it (gbd.tools.catalog) and the sentence that
%   names the page and its button, {tr, en}. id is
%     calc         the design calculated again
%     fast, final  the quick and the detailed full check
%     conditions   the conditions that are not met, on the page of the full check
%     fea          the missing finite element analyses
%     housing      the housing and the planet carrier sized
%     materials    another material
%     heat, dfm    the heat treatment, the manufacturability
%     edit         the part editor
%     draw, catia  the drawings, the parts built in CATIA
%     box          the accessory gearbox

PAGES = struct('calc', 'design.engine', 'fast', 'design.audit', 'final', 'design.audit', 'conditions', 'design.audit', ...
    'fea', 'design.fea', 'housing', 'cad.mounts', 'materials', 'design.materials', 'heat', 'production.heat', ...
    'dfm', 'production.dfm', 'edit', 'cad.partedit', 'draw', 'cad.drawings', 'catia', 'cad.parts', 'box', 'design.agb');
page = PAGES.(id);
text = gbd.calc.shared.say(['statuspage_do_' id]);
end
