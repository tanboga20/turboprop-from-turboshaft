function B = form(id, D_m, blades)
%FORM A published blade as geometry: a scaled propeller to analyse or to draw.
%   B = gbd.blade.form(id, D_m, blades) with the id of data/blades/forms.csv, the diameter [m]
%   and the number of blades. B: .id .family .blades .D .r .c .beta .tc .cld (as
%   gbd.blade.analyse wants them); beta is the angle for 0 deg at 75 % of the radius.
D = gbd.blade.data();
T = D.forms(D.forms.id == id, :);
if isempty(T)
    error('gbd:blade:form', 'No blade form "%s" in data/blades/forms.csv.', id);
end
x = linspace(T.r_R(1), 0.995, 41)';
B.id = char(id);
B.family = 'clarky';
B.cld = 0 * x;
if ~all(isnan(T.cl_design))
    B.family = 'naca16';
    B.cld = interp1(T.r_R, T.cl_design, x, 'pchip');
end
B.blades = blades;
B.D = D_m;
B.r = x * D_m / 2;
B.c = interp1(T.r_R, T.c_D, x, 'pchip') * D_m;
B.tc = interp1(T.r_R, T.t_c, x, 'pchip');
B.beta = interp1(T.r_R, T.twist_deg, x, 'pchip');
end
