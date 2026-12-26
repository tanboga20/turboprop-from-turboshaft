function H = madeOf(H, kinds, class)
%MADEOF The steel of standard parts, with its source.
%   H = gbd.cad.plan.madeOf(H, kinds, class): H are rows as gbd.cad.plan.hardware lists them, new
%   are material_tr/_en and class_source_tr/_en. kinds has one name for each row: 'bolt', 'nut',
%   'washer', 'pin' or 'ring' as in data/cad/fastener_classes.csv, 'other' for a part the table
%   does not have. class is the property class of the bolt, as '8.8'; '' where none is chosen; a cell
%   has one for each row.
%   A row the table has no steel for says that its class is not chosen. Without a row H gets the
%   new fields all the same, so that lists of parts can be put behind each other.

root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
made = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'fastener_classes.csv'), {});
if isempty(H)
    [H(1).material_tr, H(1).material_en, H(1).class_source_tr, H(1).class_source_en] = deal('');
    H(1) = [];
end
free = ismissing(made.bolt_class) | made.bolt_class == "";      % the class of a bolt says nothing here
class = repmat(cellstr(class), 1, 1 + (ischar(class) || isstring(class)) * (numel(H) - 1));
for k = 1:numel(H)
    c = made(made.part == kinds{k} & (made.bolt_class == class{k} | free), :);
    if isempty(c)
        [H(k).material_tr, H(k).material_en] = deal(gbd.ui.str('cadbom_hardware_material', 'tr'), gbd.ui.str('cadbom_hardware_material', 'en'));
        [H(k).class_source_tr, H(k).class_source_en] = deal('–');
    else
        [H(k).material_tr, H(k).material_en] = deal(char(c.material_tr), char(c.material_en));
        [H(k).class_source_tr, H(k).class_source_en] = deal(char(c.source_tr), char(c.source_en));
    end
end
end
