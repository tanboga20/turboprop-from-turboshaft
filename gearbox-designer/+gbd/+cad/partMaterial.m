function M = partMaterial(part)
%PARTMATERIAL The material a part of the plan has in CATIA and in ANSYS.
%   M = gbd.cad.partMaterial(part), part a numbered part (gbd.cad.numbering). Its grade is
%   part.grade, or that of its kind when the field is empty (gbd.cad.grade). Fields of M:
%     name      ASCII, one per material: the name of the grade; for an envelope with the
%               file name of the part behind it, 'AISI 52100 envelope RGB-09-001'
%     grade     id of the grade
%     envelope  true for a solid that stands for a whole bearing or a set of rollers
%     rho       density [kg/m³]: that of the mass model (gbd.cad.material) times part.fill, so
%               that volume times density is the mass of the app, also for an envelope,
%               which is part rings and rollers and part air
%     E, nu, alpha, Rp02, Rm   [MPa], [-], [1/K], [MPa], [MPa]; NaN for an unknown value
%     T0        [°C] where the mean of alpha starts
%     text_tr, text_en   condition, what the density is, the range of alpha, the sources;
%               for an envelope first what the solid stands for
%   M is [] for a part without a material: a bought part of the oil system, which only its
%   maker knows.
%   Errors: gbd:cad:grade for a kind without a grade, that of gbd.cad.material.

id = '';
M = [];
if isempty(part.material)
    return
end
if isfield(part, 'grade')
    id = char(part.grade);
end
if isempty(id)
    T = gbd.cad.grade();
    k = arrayfun(@(s) any(strtrim(split(s, ",")) == string(part.kind)), T.kinds);
    if nnz(k) ~= 1
        error('gbd:cad:grade', 'No grade for a part of the kind %s.', part.kind);
    end
    id = char(T.id(k));
end
g = gbd.cad.grade(id);
fill = part.fill;
M = struct('name', g.name, 'grade', id, 'envelope', strcmp(part.kind, 'bearing'), ...
    'rho', gbd.cad.material(part.material).rho * 1e9 * fill, 'E', g.E_MPa, 'nu', g.nu, ...
    'alpha', g.alpha_1_K, 'Rp02', g.Rp02_MPa, 'Rm', g.Rm_MPa, 'T0', g.alpha_lo_C, ...
    'text_tr', '', 'text_en', '');
text = gbd.calc.shared.say('cadmaterial_text', {g.state_tr, g.state_en}, M.rho, g.alpha_lo_C, ...
    g.alpha_hi_C, {g.source_tr, g.source_en});
if M.envelope
    M.name = [g.name ' envelope ' part.file];
    text = strcat(gbd.calc.shared.say('cadmaterial_envelope', ...
        {gbd.ui.fmt(fill, 'tr', 'Significant', 3), gbd.ui.fmt(fill, 'en', 'Significant', 3)}), {' '}, text);
end
[M.text_tr, M.text_en] = deal(text{:});
end
