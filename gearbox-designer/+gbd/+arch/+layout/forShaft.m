function in = forShaft(in, key)
%FORSHAFT The inputs for the shaft key of a design, with the diameters the app has given it.
%   in = gbd.arch.layout.forShaft(in, key): key is the field of the shaft in the design ('inp',
%   'mid', 'idler', 'quill', 'inter' or 'prop'). Where in.sized.(key) = [d_o d_i] [mm] is there
%   (gbd.size.shafts), the search for the least diameter starts at d_o and keeps the share
%   d_i/d_o of the bore, so a shaft that is strong enough there gets exactly these diameters.
%   Without it in stays as it is.

if ~isfield(in, 'sized') || ~isfield(in.sized, key)
    return
end
d = in.sized.(key);
[in.shaft_d0_stage1, in.shaft_d0_prop, in.shaft_bore] = deal(d(1), d(1), d(2) / d(1));
end
