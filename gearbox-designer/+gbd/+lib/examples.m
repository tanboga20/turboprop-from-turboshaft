function T = examples()
%EXAMPLES Example library (data/examples.csv) as a long table, one row per value.
%   T = gbd.lib.examples() has the columns example, param, value, source and source_en
%   (string, read as written whatever the Windows locale) and typed (cell), the value in
%   the type of its input's definition (gbd.params.definitions): a number or a row of
%   numbers ('3 4 5' gives [3 4 5], 'NaN' an optional input not given) or a choice as
%   char. The rows name_tr and name_en give the name an example shows in the list,
%   engine_id and propeller_id the entries of the engine and propeller libraries it
%   takes; their typed value is char. An example without name rows (the stage-level
%   case pt6_ts1) holds values for validation only and is not in the list.
%   source names the document and page of a value in Turkish, or says it is an
%   assumption or a default; source_en says the same in English (the English report
%   shows it). gbd.lib.applyExample writes an example to the registry.
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'examples.csv');
T = gbd.lib.readLibrary(file, {});
for v = {'source', 'source_en'}
    T.(v{1})(ismissing(T.(v{1}))) = "";
end
defs = gbd.params.definitions();
typed = cell(height(T), 1);
for k = 1:height(T)
    d = defs(strcmp({defs.id}, T.param(k)));
    if ~isempty(d) && strcmp(d.type, 'number')
        typed{k} = str2double(split(strtrim(T.value(k))))';
    else
        typed{k} = char(T.value(k));
    end
end
T.typed = typed;
end
