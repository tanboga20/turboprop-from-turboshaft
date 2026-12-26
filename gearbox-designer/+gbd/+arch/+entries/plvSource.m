function s = plvSource()
%PLVSOURCE The source of the pitch line speed limits of the trace entries.
%   s = gbd.arch.entries.plvSource() is the source text of the limit v_max of the pitch
%   line speed, the one the stage entries of every architecture and the select entry
%   give their v_max rows: NASA RP-1152, Table 1, PDF p. 9, footnote a (aircraft, high
%   precision). It is the Turkish of the row srcnote_32 of data/strings, as every
%   source of the trace is Turkish; the English page shows that row's English.

s = gbd.ui.str('srcnote_32', 'tr');
end
