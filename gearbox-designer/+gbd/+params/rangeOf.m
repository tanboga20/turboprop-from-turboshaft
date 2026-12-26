function [lo, hi] = rangeOf(reg, id)
%RANGEOF Live allowed range of a number input of a parameter registry.
%   [lo, hi] = gbd.params.rangeOf(reg, id) returns the range the value of number input
%   id must lie in now, given the other values held by gbd.params.Registry reg: its
%   static [lo, hi] from gbd.params.definitions, narrowed by the bound rules there that
%   compute a bound from other values. For the propeller speed, for example,
%       n_out_rpm/i_hi <= n_prop_rpm <= min(n_prop_max_rpm, n_out_rpm/i_lo, n_static_max)
%   and n_prop_rpm < 60 a(0)/(pi D_prop_m), the static tip Mach number below one, with
%   i_lo and i_hi the ends of the ratio hull of the architectures the design may take
%   (gbd.arch.hull; 6.933 and 37.156 for M1) and n_static_max = M_tip_static_max a(0)
%   60/(pi D_prop_m) when that optional limit is given.
%
%   A rule does not narrow the range while one of its inputs is unfilled or is an
%   optional input not given. A side is NaN while its bound cannot be computed because
%   a value it needs is in conflict (reg.conflicts says which). A bound can exclude its
%   own value: the cruise speed must stay below 3.6 M_tip_max a. lo and hi are NaN for
%   a choice or a derived value.
[lo, hi] = reg.liveRange(id);
end
