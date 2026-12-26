function id = of(in, kind)
%OF The material of a kind of part in a design.
%   id = gbd.mat.of(in, kind): in the inputs of a run (gbd.arch.baseInputs, R.in of a result), kind
%   of gbd.cad.newPart. id is the grade in in.mat of the component the kind belongs to; where
%   in names none, the one the app takes without a choice (gbd.mat.today), '' if it has none.

id = '';
part = kind;
if strcmp(kind, 'bearing')
    part = 'race';
end
if isstruct(in) && isfield(in, 'mat') && isfield(in.mat, part)
    id = in.mat.(part);
end
if isempty(id)
    id = gbd.mat.today(kind);
end
end
