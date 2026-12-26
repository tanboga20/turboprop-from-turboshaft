function P = crownOn(P, um)
%CROWNON The crown on the teeth of the planets that drive the propeller, as made parts.
%   P = gbd.cad.plan.crownOn(P, um): P a plan of gbd.cad.plan.finish, um the crown at both
%   ends of the teeth [µm] from gbd.calc.housingfea.planetCrown, [] while it is not known.
%
%   Under load the housing tilts the carrier, and the planets roll askew in the sun and the
%   ring. Teeth that fall away a little towards both ends keep the load off their edges. The
%   planet of the last stage gets gear.crown and the parameter lead_crown, both in mm, from
%   which drawing, route and inspection plan take it. The body in CATIA has straight teeth: a
%   few µm cannot be seen on it.
%   P.layout.crown tells: state 'known', 'open' (the housing has not been computed: the finding
%   planet_crown_open says where to do it) or 'none' (no planets on a coupling: M0 and M3);
%   part, the id of the planet; um; text_tr, text_en.

C = struct('state', 'none', 'part', '', 'um', [], 'text_tr', '', 'text_en', '');
ids = {P.parts.id};
planets = ids(~cellfun(@isempty, regexp(ids, '^planet\d?$', 'once')));
if ~any(strcmp(P.layout.coupling.type, {'coupling', 'diaphragm'})) || isempty(planets)
    P.layout.crown = C;
    return
end
C.part = planets{end};
if isempty(um)
    C.state = 'open';
    F = gbd.cad.plan.finding('planet_crown_open');
    [C.text_tr, C.text_en] = deal(F.msg_tr, F.msg_en);
    P.findings = [reshape(P.findings, 1, []), F];
else
    C.state = 'known';
    C.um = um;
    k = find(strcmp(ids, C.part));
    P.parts(k).gear.crown = um / 1000;
    P.parts(k).params(end + 1) = struct('name', 'lead_crown', 'value', um / 1000, 'unit', 'mm', ...
        'source', 'calc:gbd.calc.housingfea.planetCrown');
    text = gbd.calc.shared.say('cadplan_planet_crown', um);
    [C.text_tr, C.text_en] = text{:};
end
P.layout.crown = C;
end
