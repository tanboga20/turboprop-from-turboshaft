function d = shaftsOf(L)
% The outer diameters of the input and intermediate shafts of the design L by their codes.
d = struct('in', L.inp.sh.d_o, 'mid', L.mid.sh.d_o);
end
