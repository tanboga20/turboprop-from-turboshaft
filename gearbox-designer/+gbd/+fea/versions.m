function v = versions(id, folder)
%VERSIONS The version of a finite element calculation: the fingerprint of the files it needs.
%   v = gbd.fea.versions(id) for the analysis id (gbd.fea.analyses), from data/fea/code.csv,
%   the list make_fea_results.m writes: every program file and data file of the analysis with
%   its hash (gbd.fea.codeHash). The compiled app cannot read its own program files, so the
%   list travels with it. '' as long as there is no list.
%   T = gbd.fea.versions() is that list, a table with the columns analysis, file and hash.
%   gbd.fea.versions(id, folder) and gbd.fea.versions('', folder) read the list of another
%   folder; without a folder the list is read once per MATLAB session and again when the file
%   has changed.

persistent kept stamp
if nargin < 2
    folder = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'fea');
end
file = fullfile(folder, 'code.csv');
d = dir(file);
now = '';
if ~isempty(d)
    now = sprintf('%s %d %.0f', file, d.bytes, d.datenum * 86400);
end
if isempty(stamp) || ~strcmp(stamp, now)
    if isempty(d)
        T = table(strings(0, 1), strings(0, 1), strings(0, 1), 'VariableNames', {'analysis', 'file', 'hash'});
    else
        T = readtable(file, 'Delimiter', ';', 'TextType', 'string', 'Format', '%s%s%s', 'Encoding', 'UTF-8');
    end
    kept = struct('T', T, 'v', struct());
    for A = gbd.fea.analyses()
        k = T.analysis == A.id;
        kept.v.(A.id) = '';
        if any(k)
            kept.v.(A.id) = gbd.fea.sha256(strjoin(sort(T.file(k) + " " + T.hash(k)), newline));
        end
    end
    stamp = now;
end
if nargin < 1 || isempty(id)
    v = kept.T;
else
    v = kept.v.(id);
end
end
