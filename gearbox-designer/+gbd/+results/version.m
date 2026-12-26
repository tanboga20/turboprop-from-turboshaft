function v = version(anew)
%VERSION The version of the calculation of a design: the fingerprint of its program and data files.
%   v = gbd.results.version() is 16 hexadecimal digits from the files of gbd.results.files
%   (gbd.fea.codeHash: comments do not count). It is worked out once per session, and again with
%   gbd.results.version(true).
%   The compiled app cannot read its own program files. It takes the version from
%   data/results/code.txt, which build_exe writes (gbd.results.writeVersion), and v is '' without it.
%   A stored result counts only for the version that calculated it (gbd.results.key).

persistent kept
if ~isempty(kept) && (nargin < 1 || ~anew)
    v = kept;
    return
end
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
v = '';
if isdeployed
    file = fullfile(root, 'data', 'results', 'code.txt');
    if isfile(file)
        v = strtrim(fileread(file));
    end
else
    list = gbd.results.files(root);
    h = strings(size(list));
    for k = 1:numel(list)
        h(k) = gbd.fea.codeHash(char(fullfile(root, list(k))));
    end
    v = gbd.fea.sha256(strjoin(list + " " + h, newline));
    v = v(1:16);
end
kept = v;
end
