function fea = feaOf(res, Q, key, quick)
%FEAOF Which finite element analyses of a design have a result.
%   fea = gbd.status.feaOf(res, Q, key) for the design res, the results Q (gbd.fea.Store) and what tells
%   the design from others (the field sized of gbd.status.snapshot) has a field per analysis
%   (gbd.fea.analyses), a struct with
%     n               its calculations (gbd.fea.casesOf)
%     found           how many of them have a result
%     state           what these say (gbd.fea.verdict), '' without one
%     why_tr/en       why, in one sentence
%     mark            the keys of the calculations
%   fea = gbd.status.feaOf(res, Q, key, true) is [] while the keys are not known. Finding them takes a
%   few seconds, once per design. Those of the last designs are kept.

persistent kept
if isempty(kept)
    kept = struct('key', {}, 'cases', {});
end
k = find(strcmp({kept.key}, key), 1);
if isempty(k)
    if nargin > 3 && quick
        fea = [];
        return
    end
    kept = [struct('key', key, 'cases', keysOf(res)), kept(1:min(end, 3))];
    k = 1;
end
fea = struct();
for A = gbd.fea.analyses()
    keys = kept(k).cases.(A.id);
    R = cellfun(@(c) find(Q, c), keys, 'UniformOutput', false);
    R = [R{:}];
    x = struct('n', numel(keys), 'found', numel(R), 'state', '', 'why_tr', '', 'why_en', '', 'mark', strjoin(keys, ' '));
    if ~isempty(R)
        v = gbd.fea.verdict(R);
        [x.state, x.why_tr, x.why_en] = deal(v.state, v.meaning_tr, v.meaning_en);
        if strcmp(v.state, 'not_evaluated') && ~isempty(v.why_tr)
            [x.why_tr, x.why_en] = deal(v.why_tr, v.why_en);
        end
    end
    fea.(A.id) = x;
end
end

function s = keysOf(res)
% The keys of the calculations of each analysis, none where a value of the engine is missing (the page
% FEA results says which).
s = struct();
D = gbd.fea.designOf(res, res.arch);
for A = gbd.fea.analyses()
    try
        c = gbd.fea.casesOf(D, A.id);
        s.(A.id) = {c.key};
    catch
        s.(A.id) = {};
    end
end
end
