function K = checklist(sheet)
%CHECKLIST What the drawing CATIA makes of a sheet must hold, for gbd.cad.compareSheet.
%   K = gbd.cad.drw.checklist(sheet), sheet of gbd.cad.drawingPlan or of
%   gbd.cad.drw.readSheetFile, whose partNo is ''. sheet.gdtMode 'native' says
%   that CATIA makes the tolerance frames as its own objects; without it, or with 'prims',
%   they are drawn like the rest of the sheet. Fields:
%     id, partNo  by which a report may name the sheet
%     views       name, type, scale
%     dims        name, value [mm, not rounded], before, after (the texts beside the value)
%     texts       text, place (the layer of gbd.cad.drw.prim), one element for each text that is
%                 not part of a view or a dimension: title block, tables, notes, frames, balloons.
%                 A text that stands twice is here twice
%     frames      name (the key of the proposal), type, text ('Ø0,02 Ⓜ | A | B') and shown (the
%                 same after the sign of the characteristic) of the frames CATIA makes itself
%     drawn       line, circle, arc: how many of them CATIA draws
%     spare       texts and drawn of the frames that CATIA makes itself: they come on the sheet
%                 where it fails to
%     exports     name, type of the exported files
%     planned     how many views, dimensions, texts, frames and files that is
%   Texts are as gbd.cad.drw.sheetText writes them for CATIA.

native = isfield(sheet, 'gdtMode') && strcmp(sheet.gdtMode, 'native');
K = struct('id', sheet.id, 'partNo', '');
if isfield(sheet, 'title')
    K.partNo = sheet.title.partNo;
end
v = reshape(sheet.views, 1, []);
K.views = struct('name', {v.name}, 'type', {v.type}, 'scale', {v.scale});
d = reshape(sheet.dims, 1, []);
K.dims = struct('name', {}, 'value', {}, 'before', {}, 'after', {});
if ~isempty(d)
    K.dims = struct('name', {d.id}, 'value', {d.nominal}, 'before', {d.before}, 'after', {d.after});
end
own = native & strcmp({sheet.prims.layer}, 'gdt');
[K.texts, K.drawn] = shownBy(sheet.prims(~own));
[spare, drawn] = shownBy(sheet.prims(own));
K.spare = struct('texts', {{spare.text}}, 'drawn', drawn);
K.frames = struct('name', {}, 'type', {}, 'text', {}, 'shown', {});
if native
    for f = reshape(sheet.frames, 1, [])
        text = gbd.cad.drw.sheetText(strjoin(f.cells(2:end), ' | '));
        K.frames(end + 1) = struct('name', f.key, 'type', f.characteristic, 'text', text, ...
            'shown', [f.cells{1} ' ' text]);
    end
end
type = {'pdf', 'dxf'};
K.exports = struct('name', strcat(sheet.id, '.', type), 'type', type);
K.planned = numel(K.views) + numel(K.dims) + numel(K.texts) + numel(K.frames) + numel(K.exports);
end

function [texts, drawn] = shownBy(p)
% The texts of some elements with their layers, and the number of lines, circles and arcs.
type = {p.type};
at = strcmp(type, 'text');
texts = struct('text', cellfun(@gbd.cad.drw.sheetText, {p(at).text}, 'UniformOutput', false), 'place', {p(at).layer});
drawn = struct('line', nnz(strcmp(type, 'line')), 'circle', nnz(strcmp(type, 'circle')), 'arc', nnz(strcmp(type, 'arc')));
end
