function res = widened(res)
%WIDENED A design whose housing is as wide as its sized walls ask for.
%   res = gbd.cad.plan.widened(res) for a gbd.run result with a design: res.detail.wider [mm], how much the
%   diameter of the housing grew after its walls were sized (gbd.cad.oil.sumpWider), is added to that of the
%   calculation, res.R.best.env.D_z, and is 0 then. Without the field the design stays as it is.

if isfield(res, 'detail') && isstruct(res.detail) && isscalar(res.detail) && isfield(res.detail, 'wider') ...
        && ~isempty(res.detail.wider)
    res.R.best.env.D_z = res.R.best.env.D_z + res.detail.wider;
    res.detail.wider = 0;
end
end
