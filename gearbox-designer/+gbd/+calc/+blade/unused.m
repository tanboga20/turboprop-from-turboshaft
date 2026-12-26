function off = unused(in)
%UNUSED The inputs of the blade page that this calculation does not read.
%   off = gbd.calc.blade.unused(in) is a cellstr of input ids: the section family and the lift
%   coefficient for a test propeller, climb or loiter without its speed, the time shares unless
%   the use is mixed, and the aircraft without its lift over drag.

word = @(id, w) isfield(in, id) && isequal(char(string(in.(id))), w);
open = @(id) ~isfield(in, id) || isempty(in.(id));
off = {};
if ~word('bl_way', 'own')
    off = [off, {'bl_family', 'bl_lift'}];
end
if open('bl_up_V')
    off = [off, {'bl_up_h', 'bl_up_P', 'bl_up_t', 'bl_climb_ms'}];
end
if open('bl_lo_V')
    off = [off, {'bl_lo_h', 'bl_lo_P', 'bl_lo_t'}];
end
if ~word('bl_use', 'mixed')
    off = [off, {'bl_up_t', 'bl_cr_t', 'bl_lo_t'}];
end
if open('bl_LD')
    off = [off, {'bl_m_kg', 'bl_span_m', 'bl_engines', 'bl_climb_ms'}];
end
off = unique(off);
end
