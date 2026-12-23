function [x, top] = quillShaft(T, n, L, m_disc, in)
%QUILLSHAFT A shaft that carries torque only to a floating sun: diameter and critical speed.
%   x = gbd.arch.layout.quillShaft(T, n, L, m_disc, in)
%   [x, top] = gbd.arch.layout.quillShaft(...)
%
%   The shaft drives the sun of a planetary stage. The sun floats between its planets,
%   so the shaft has no bearing in the gearbox and carries no bending moment and no
%   axial force. T [N·m] and n [rpm] are its torque and speed, L [mm] its length, m_disc
%   [kg] the mass of the sun and in the legacy-form inputs (gbd.arch.baseInputs).
%     - legacy size_shaft gives the smallest diameter from shaft_d0_stage1 on with the
%       torque alone: fatigue with T, limit load with K_over T;
%     - legacy critical_speed ('simply_supported') gives the first bending critical
%       speed: both ends simply supported, the sun as a disc at mid-span (stiffness
%       48 E I/L^3), the shaft's own mass added by Dunkerley's formula.
%   x has the fields M = 0 [N·m], F_a = 0 [N], n [rpm], L [mm] (its length, as given),
%   sh (size_shaft), n_cr [rpm] and ncr_ok (n_cr >= ncr_margin n_cont_max n). x is []
%   when size_shaft finds no diameter up to shaft_d_max; top is then the legacy
%   shaft_check at the largest diameter it tried, which a message names
%   (gbd.arch.layout.shaftReading), and [] when a diameter passes.

x = [];
top = [];
s.M = 0;
s.F_a = 0;
s.n = n;
s.L = L;
limits = {T, 0, 0, in.K_over * T, 0, 0};
s.sh = size_shaft(limits{:}, in.shaft_d0_stage1, in);
if isempty(s.sh)
    if nargout > 1
        top = largestCheck(limits, in.shaft_d0_stage1, in);
    end
    return
end
s.n_cr = critical_speed('simply_supported', s.sh.d_o, s.sh.d_i, L, m_disc, [], in);
s.ncr_ok = s.n_cr >= in.ncr_margin * in.n_cont_max * n;
x = s;
end
