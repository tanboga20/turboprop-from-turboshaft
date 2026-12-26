function p = inputLine()
%INPUTLINE The turbine and the line from it to the gearbox: the values of the T700.
%   p = gbd.calc.torsion.inputLine() has the fields a design does not give:
%     J_PT_kgm2       inertia of the power turbine with its output shaft: 0.084 kg·m²
%                     (J_PT = 0.062 ft lbf s² of NASA TM-100991, Table A.1)
%     J_hub_kgm2      inertia of the coupling at the gearbox: 0.0006 kg·m², an assumption,
%                     estimated from the size of a diaphragm coupling for this torque
%     k_input_Nmrad   stiffness of the line between the turbine and that coupling, in
%                     series: the rear stub of the turbine (50/30 mm, 80 mm long), a
%                     diaphragm pack (9.3e5 N·m/rad), the floating shaft (66/63 mm, 550 mm)
%                     and a second pack
%   and G [Pa], the shear modulus of steel. All but J_PT are assumptions
%   of the app for the T700 example. Another engine has its own.

p.G = 79.5e9;
k = @(d_o, d_i, L) p.G * pi / 32 * (d_o^4 - d_i^4) / L;
pack = 9.3e5;
p.J_PT_kgm2 = 0.084;
p.J_hub_kgm2 = 0.0006;
p.k_input_Nmrad = 1 / (1 / k(0.050, 0.030, 0.08) + 1 / k(0.066, 0.063, 0.55) + 2 / pack);
end
