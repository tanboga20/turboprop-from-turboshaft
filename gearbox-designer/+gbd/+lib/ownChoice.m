function [own, oneSided] = ownChoice(source_tr, source_en)
%OWNCHOICE Which rows of a data file rest on a choice and not on a document.
%   [own, oneSided] = gbd.lib.ownChoice(source_tr, source_en) takes the Turkish and the
%   English source texts of the rows and gives two logical columns. own is true where both
%   say that the value is an assumption of the app or was chosen for the example. Such a row
%   needs no address, also where only a part of it is assumed. oneSided is true where only
%   one of the two languages says so, which is a mistake of the row. The loaders of the
%   data files ask here (gbd.agb.data, gbd.prod.data, gbd.maint.data, gbd.mat.data).

tr = marked(source_tr, 'uygulamanın varsayımı|bu örnek için');
en = marked(source_en, 'assumption of the app|app assumption|for (this|the) example');
own = tr & en;
oneSided = tr ~= en;
end

function tf = marked(s, words)
s = reshape(cellstr(fillmissing(string(s), 'constant', "")), [], 1);
tf = ~cellfun(@isempty, regexpi(s, words, 'once'));
end
