function tf = isWritten(res, w)
%ISWRITTEN Whether a design is the settled design of a record.
%   tf = gbd.size.isWritten(res, w): w is what gbd.size.written wrote. True when the design res has the
%   arrangement, the teeth and the mass of w. False for a w that is empty or has not all of its fields.

tf = isstruct(w) && isscalar(w) ...
    && all(isfield(w, {'inputs', 'arch', 'teeth', 'stage', 'mass_kg', 'least', 'grades', 'told'}));
if ~tf
    return
end
c = gbd.arch.choice(res, res.R.best, '');
tf = strcmp(c.arch, w.arch) && isequal(c.teeth, w.teeth) && numel(c.stage) == numel(w.stage) ...
    && max(abs([[c.stage.mn] - [w.stage.mn], [c.stage.psi] - [w.stage.psi]])) < 1e-9 ...
    && abs(gbd.arch.massOf(res.R.best) / w.mass_kg - 1) < 1e-6;
end
