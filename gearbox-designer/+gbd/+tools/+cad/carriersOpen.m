function tf = carriersOpen(res, S)
%CARRIERSOPEN Whether a sized design still has planet carriers whose plates nobody has sized.
%   tf = gbd.tools.cad.carriersOpen(res, S): res the design, S the inputs of the tool cad.mounts as
%   gbd.tools.cad.sizedDesign keeps them. The plates take the PDE Toolbox (gbd.calc.carrierfea.sizeCarriers).
%   Without it they stay as the rules have them, and the design does not count as finished.

tf = isstruct(S) && isfield(S, 'walls') && istable(S.walls) && ~isempty(gbd.arch.parts(res).planetary) ...
    && ~(isfield(S, 'carriers') && istable(S.carriers) && height(S.carriers) > 0);
end
