function d = propStart(in)
%PROPSTART The smallest propeller shaft that keeps its critical speed clear [mm].
%   d = gbd.arch.layout.propStart(in) is the first outer diameter, from the start of the
%   other shafts on (shaft_d0_stage1, in steps of shaft_step), at which the shaft with the
%   overhung propeller has a bending critical speed (legacy critical_speed 'overhung', over
%   prop_span and prop_overhang) of at least ncr_margin n_cont_max n_prop; shaft_d_max when
%   none has. The search of an architecture sizes the shaft for its loads from a first
%   diameter on (shaft_d0_prop) and drops a design whose critical speed is too low; started
%   here, the propeller shaft of a small engine is made stiff enough instead. in are the
%   legacy-form inputs (gbd.arch.baseInputs).

for d = in.shaft_d0_stage1:in.shaft_step:in.shaft_d_max
    n_cr = critical_speed('overhung', d, in.shaft_bore * d, in.prop_span, in.m_prop, in.prop_overhang, in);
    if n_cr >= in.ncr_margin * in.n_cont_max * in.n_prop
        return
    end
end
end
