function [s, c] = nameOf(r, code, L)
%NAMEOF The arrangement, the teeth, the modules and the widths of a design as one text.
%   s = nameOf(r) names the design that the run r shows, s = nameOf(r, code, L) the design L of the
%   arrangement code that r searched. c is that design as a choice for gbd.run (gbd.arch.choice).

if nargin < 2
    [code, L] = deal(r.arch, r.R.best);
end
if ~strcmp(code, r.arch)
    r.arch = code;
    r.R = r.candidates(strcmp({r.candidates.code}, code)).R;
end
c = gbd.arch.choice(r, L, 'mass');
s = jsonencode({c.arch, c.teeth, [c.stage.mn], [c.stage.psi]});
end
