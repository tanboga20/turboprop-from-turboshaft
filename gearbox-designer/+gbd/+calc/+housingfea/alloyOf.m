function id = alloyOf(res)
%ALLOYOF The casting alloy of the housing of a design.
%   id = gbd.calc.housingfea.alloyOf(res): res a gbd.run result with a design, id a grade of the material library. It is
%   the one the design was given for its housing (R.in.mat.housing), else A357.

id = 'A357';
in = res.R.in;
if isfield(in, 'mat') && isfield(in.mat, 'housing') && ~isempty(in.mat.housing)
    id = char(in.mat.housing);
end
end
