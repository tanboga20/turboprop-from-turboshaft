function [n, n_disc, n_shaft] = critical(model, d_o, d_i, L, m_d, a, x, mat)
%CRITICAL The first bending critical speed of a hollow shaft on rigid bearings.
%   n = gbd.calc.shaft.critical(model, d_o, d_i, L, m_d, a, x, mat)
%   [n, n_disc, n_shaft] = gbd.calc.shaft.critical(...)
%
%   d_o, d_i the outer and inner diameter, L the span between the bearings, a the
%   overhang and x the place of the disc from the left bearing [mm], m_d the disc mass
%   [kg]; mat has the fields E [MPa] and rho [kg/mm³]. n, n_disc and n_shaft in rpm:
%     'simply_supported'  the disc at x between the bearings (x empty: L/2), the
%                         stiffness at the disc k = 3 E I L/(x² (L - x)²) (48 E I/L³ at
%                         mid-span), the disc alone n_disc = sqrt(k/m_d); the shaft's own
%                         mass alone n_shaft, the first mode of a uniform simply supported
%                         beam (pi/L)² sqrt(E I/mu); the two combined by Dunkerley's
%                         formula, 1/w² = m_d/k + 1/w_s². m_d = 0 gives the shaft alone
%                         (n_disc Inf). The design's model (gbd.arch.layout.gearShaft); at
%                         x = L/2 it equals legacy critical_speed.
%     'overhung'          the disc a beyond the outer bearing, k = 3 E I/(a² (L + a)),
%                         n = n_disc = sqrt(k/m_d), the shaft's own mass neglected
%                         (n_shaft NaN), as legacy critical_speed; m_d = 0 gives Inf.
%   Sources: the design's critical speed model (legacy critical_speed); the disc on its
%   spring w = sqrt(c/m): Springer Handbook of Mechanical Engineering (2021), 15.3.5,
%   (15.80)-(15.81), and the course notes (ders notu: Miller ve Akslar, s. 65); the
%   stiffnesses from Shigley 10th ed., Table A-9.
%   Error gbd:calc:shaftModel for another model (a programming error).

E = mat.E;                                   % N/mm²
I = pi / 64 * (d_o^4 - d_i^4);               % mm⁴
switch model
    case 'simply_supported'
        if isempty(x)
            x = L / 2;
        end
        k = 3 * E * I * L / (x^2 * (L - x)^2) * 1e3;     % N/m
        m_sh = mat.rho * pi / 4 * (d_o^2 - d_i^2) * L;   % kg
        w_s = (pi / (L / 1000))^2 * sqrt(E * 1e6 * I * 1e-12 / (m_sh / (L / 1000)));
        w_d = sqrt(k / m_d);
        w = 1 / sqrt(m_d / k + 1 / w_s^2);
    case 'overhung'
        k = 3 * E * I / (a^2 * (L + a)) * 1e3;           % N/m
        w_d = sqrt(k / m_d);
        w_s = NaN;
        w = w_d;
    otherwise
        error('gbd:calc:shaftModel', 'Unknown shaft model ''%s''.', model);
end
rpm = 60 / (2 * pi);
n = w * rpm;
n_disc = w_d * rpm;
n_shaft = w_s * rpm;
end
