function C = casesOf(res, id)
%CASESOF What a finite element analysis has to calculate for a design.
%   C = gbd.fea.casesOf(res, id) for the design res (gbd.run) and the analysis id
%   (gbd.fea.analyses) is a struct array, one element per calculation: the root of each gear,
%   the carrier of each planetary stage, the housing under each load, the housing at its
%   temperature, the whole drive train. It is empty for a gearbox without such a part. The
%   fields
%     analysis             the analysis
%     part                 its number in the analysis, from 1
%     label_tr, label_en   the part or the load
%     in                   all inputs of the calculation: the values of the design, for the
%                          rest the default values of its page (gbd.calc.defaults)
%     titles               per input that comes from the design, {tr, en}: where from
%     key                  the fingerprint of the calculation (gbd.fea.fingerprint)
%   These are the inputs the page of the analysis has after "Tasarımdan al".

A = gbd.fea.analyses(id);
S = gbd.calc.(A.id).spec();
sets = S.fromDesign(res);
C = struct('analysis', {}, 'part', {}, 'label_tr', {}, 'label_en', {}, 'in', {}, 'titles', {}, 'key', {});
for k = 1:numel(sets)
    s = sets(k);
    in = gbd.calc.defaults(S);
    titles = struct();
    for name = reshape(fieldnames(s.values), 1, [])
        d = S.inputs(strcmp({S.inputs.id}, name{1}));
        v = s.values.(name{1});
        if isempty(d) || (strcmp(d.type, 'choice') && ~any(strcmp(d.choices, char(v))))
            continue                                % as the page does: the field keeps its value
        end
        in.(name{1}) = v;
        titles.(name{1}) = titleOf(s, name{1}, res);
    end
    C(k) = struct('analysis', A.id, 'part', k, 'label_tr', s.label_tr, 'label_en', s.label_en, ...
        'in', in, 'titles', titles, 'key', gbd.fea.fingerprint(A.id, in));
end
end

function t = titleOf(s, id, res)
% The title of the step of the design a value comes from; the label of the set without one.
t = {s.label_tr, s.label_en};
if isfield(s, 'entry') && isfield(s.entry, id) && isfield(res, 'trace')
    e = res.trace(strcmp({res.trace.id}, s.entry.(id)));
    if ~isempty(e)
        t = {e(1).title_tr, e(1).title_en};
    end
end
end
