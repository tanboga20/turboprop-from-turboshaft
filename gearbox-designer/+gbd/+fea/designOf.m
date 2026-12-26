function res = designOf(res, arch)
%DESIGNOF The result of a run with the design of another of its layouts shown.
%   res = gbd.fea.designOf(res, arch) for a result of gbd.run and the code of a layout that
%   gave a design (gbd.fea.layoutsOf): its fields arch, R and trace are those of that layout.
%   The entries every layout shares stay in the trace, and those of the layout follow.

if strcmp(res.arch, arch)
    return
end
codes = {res.candidates.code};
new = res.candidates(strcmp(codes, arch));
if isempty(new) || isempty(new.R)
    error('gbd:fea:layout', 'The layout %s gave no design.', arch);
end
old = res.candidates(strcmp(codes, res.arch));
if ~isempty(old)
    res.trace = res.trace(~ismember({res.trace.id}, {old.trace.id}));
end
res.trace = [reshape(res.trace, 1, []), reshape(new.trace, 1, [])];
res.arch = arch;
res.R = new.R;
end
