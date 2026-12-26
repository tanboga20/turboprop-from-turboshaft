function s = fill(s, names)
%FILL A text of a guide with the symbols of its stage put in.
%   s = fill(s, names) replaces each {key} of the text s (or of each text of a cell) by
%   names.key, e.g. '{F}' by 'F_t1': the builders write the texts of a stage once for
%   every stage index (gbd.arch.entries.parallelStage, gbd.arch.entries.planetaryStage).

if iscell(s)
    s = cellfun(@(x) fill(x, names), s, 'UniformOutput', false);
    return
end
for k = reshape(fieldnames(names), 1, [])
    s = strrep(s, ['{' k{1} '}'], names.(k{1}));
end
end
