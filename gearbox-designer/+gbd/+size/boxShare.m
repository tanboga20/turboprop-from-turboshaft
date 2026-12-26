function p = boxShare(s, d_o, d_i, in)
%BOXSHARE The share of its strength that the propeller shaft uses with an accessory gearbox on it.
%   p = gbd.size.boxShare(s, d_o, d_i, in)
%
%   s is the shaft as gbd.arch.parts gives it, d_o and d_i its diameters [mm]; in are the sizing
%   inputs. in.box_push is the moment the gearbox adds for fatigue and at the limit load [N·m]
%   (gbd.agb.heldByBox). p is in per cent of what shaft_check allows; 0 without a gearbox.

p = 0;
if ~isfield(in, 'box_push') || ~any(in.box_push > 0)
    return
end
c = shaft_check(d_o, d_i, s.T, s.M_alt + in.box_push(1), s.F_a, s.T_lim, s.M_lim + in.box_push(2), s.F_a_lim, in);
p = 100 / min([c.n_f / in.nf_min, c.n_yield, c.n_ult]);
end
