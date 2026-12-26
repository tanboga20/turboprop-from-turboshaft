function t = designMark(res)
%DESIGNMARK What a crown or a mount of the planets belongs to, as text.
%   t = gbd.tools.cad.designMark(res): res a gbd.run result with a design. The mass and the loads of the
%   design; another design has another text, and what was found for the first one no longer counts.

[L, in] = deal(res.R.best, res.R.in);
t = sprintf('%s %.10g %.6g %.6g %.6g %.6g', char(res.arch), L.mass.total, in.T_prop, ...
    in.M_1P, in.m_prop, max(in.thrust_spectrum(:, 2)));
end
