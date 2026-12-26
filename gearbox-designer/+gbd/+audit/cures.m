function C = cures()
%CURES The remedies of the conditions of the full check (data/audit/cures.csv).
%   C = gbd.audit.cures() is a struct array, a row of the table each: id, criteria (cellstr of
%   the ids of gbd.audit.criteria it helps), order (the cheapest first), detail (the measure of
%   the design it changes), mass (whether it adds mass), what_tr and what_en.

persistent kept
if isempty(kept)
    file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'audit', 'cures.csv');
    T = gbd.lib.readLibrary(file, {'order', 'mass'});
    kept = struct('id', cellstr(T.id), 'criteria', cellfun(@(s) strtrim(strsplit(s, ',')), cellstr(T.criteria), ...
        'UniformOutput', false), 'order', num2cell(T.order), 'detail', cellstr(T.detail), ...
        'mass', num2cell(T.mass == 1), 'what_tr', cellstr(T.what_tr), 'what_en', cellstr(T.what_en));
    kept = reshape(kept, 1, []);
end
C = kept;
end
