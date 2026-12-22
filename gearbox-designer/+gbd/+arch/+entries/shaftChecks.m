function c = shaftChecks(x, sh, in)
%SHAFTCHECKS The checks of one shaft: fatigue, yield and failure at limit load.
%   c = gbd.arch.entries.shaftChecks(x, sh, in)
%
%   x is the name of the shaft ('in', 'mid', 'prop'), sh its legacy size_shaft output
%   (n_f, n_yield, n_ult) and in the legacy-form inputs (nf_min). c holds the three checks
%   n_f,x >= nf_min, n_y,x >= 1 and n_u,x >= 1 (gbd.trace.check). The shafts entry
%   (gbd.arch.entries.shafts) checks each shaft with them; the mass entry
%   (gbd.arch.entries.mass) reads those of the propeller shaft to say which one sizes it.

c = [gbd.trace.check(['n_f,' x], sh.n_f,     '>=', in.nf_min)
     gbd.trace.check(['n_y,' x], sh.n_yield, '>=', 1)
     gbd.trace.check(['n_u,' x], sh.n_ult,   '>=', 1)];
end
