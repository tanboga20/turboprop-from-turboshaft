function r = keyRow(d)
%KEYROW The row of the key table for a shaft or bore diameter d [mm], [] outside it.
K = gbd.cad.edit.standard('keys');
r = table2struct(K(K.d_lo < d & K.d_hi >= d, {'b', 'h', 't1', 't2'}));
if isempty(r)
    r = [];
end
end
