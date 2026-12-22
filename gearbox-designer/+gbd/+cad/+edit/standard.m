function T = standard(name)
%STANDARD A table of standard sizes of the part editor, each row with its source.
%   T = gbd.cad.edit.standard('ring_grooves')    the grooves of the retaining rings for
%       shafts of DIN 471, normal type: shaft diameter d1, ring s, bottom of the groove d2,
%       its width m and the least length n left beside it
%   T = gbd.cad.edit.standard('thread_reliefs')  the undercuts of external metric threads of
%       ISO 4755:1983: pitch p, thread less undercut diameter d_minus_dg, g1_min, g2_max,
%       radius r
%   T = gbd.cad.edit.standard('centre_holes')    the 60° centre holes of type A of
%       IS 2473:1975 (ISO 866): pilot d, cone d_cone, least depth t, a to part it off,
%       preferred (0 for a size to avoid), and the shaft diameters shaft_over to shaft_upto
%       the size is for (NaN where the standard gives none)
%   T = gbd.cad.edit.standard('keys')            gbd.calc.shafthub.keys (DIN 6885-1)
%   All in mm, with source_url and read_date. The sizes are dimensional facts, read from the
%   public pages named in each row.

numbers = struct( ...
    'ring_grooves', {{'d1', 's', 'd2', 'm', 'n'}}, ...
    'thread_reliefs', {{'p', 'd_minus_dg', 'g1_min', 'g2_max', 'r'}}, ...
    'centre_holes', {{'d', 'd_cone', 't', 'a', 'preferred', 'shaft_over', 'shaft_upto'}});
if strcmp(name, 'keys')
    T = gbd.calc.shafthub.keys();
    return
end
T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), ...
    'data', 'cad', [name '.csv']), numbers.(name));
end
