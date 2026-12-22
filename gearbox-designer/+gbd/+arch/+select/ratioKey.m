function e = ratioKey(err)
%RATIOKEY The ratio error of a design as the selection compares it.
%   e = gbd.arch.select.ratioKey(err) rounds the relative ratio errors err (the
%   ratio_err of design keys) to 1e-12, that is to 1e-12 of the ratio. Two tooth sets of
%   the same ratio can give errors that differ in the last bits of a double (the ratio
%   computed along different roundings); such noise is no difference in ratio and must
%   not decide a tie. gbd.arch.select.order sorts by it; a text that says why one design
%   comes before another compares the same values.

e = round(err * 1e12) / 1e12;
end
