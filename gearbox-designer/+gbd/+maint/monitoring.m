function F = monitoring(res, brg)
%MONITORING The frequencies at which the gearbox vibrates, and what a growing one means.
%   F = gbd.maint.monitoring(res)
%   F = gbd.maint.monitoring(res, brg)     brg the bearings chosen (gbd.maint.bearings)
%
%   F is a struct array (0x0 without a design), at the rated speed, one row per source:
%     id, kind       kind: 'shaft', 'mesh', 'planet_pass', 'planet', 'planet_bearing' (its
%                    outer and inner race, roller and cage) or 'bearing'
%     label_tr, label_en
%     hz             the frequency [Hz], NaN when not known
%     side_hz        a mesh: how far the lines beside it lie from it [Hz], one value per gear
%     mean_tr, mean_en       what it means when this line grows
%     reason_tr, reason_en   why hz is not known, '' otherwise
%     source_tr, source_en, source_url   source_url '' for a relation of the design itself
%   The ring of a planetary stage stands still. With n_c the speed of its carrier:
%     mesh           f = z n/60 of either gear; of a planetary stage f = z_ring n_c/60
%     planet_pass    N n_c/60
%     planet_bearing with f_r = n_planet/60 against the carrier, Z rollers of the diameter D_w
%                    on the circle D_pw (contact angle 0):
%                    outer race Z f_r/2 (1 - D_w/D_pw), inner race Z f_r/2 (1 + D_w/D_pw),
%                    roller D_pw f_r/(2 D_w) (1 - (D_w/D_pw)^2), cage f_r/2 (1 + D_w/D_pw)
%                    The outer race is the planet and turns, the pin stands still, so the
%                    cage has the speed of the inner race's relation.
%   Sources: S. J. Lacey, An Overview of Bearing Vibration Analysis, Schaeffler UK, p. 5 (the
%   relations of the bearings); M. Mosher, Understanding Vibration Spectra of Planetary Gear
%   Systems for Fault Detection, NASA Ames, 2003 (the lines of a planetary stage lie at
%   multiples of the planet pass; without a whole number of ring teeth per planet the mesh
%   frequency itself is weak).
%   The catalogue of the main bearings gives no number of rollers, so their lines are not
%   known; a representative bearing has none either.

if nargin < 2
    brg = [];
end
say = @gbd.calc.shared.say;
F = struct('id', {}, 'kind', {}, 'label_tr', {}, 'label_en', {}, 'hz', {}, 'side_hz', {}, 'mean_tr', {}, ...
    'mean_en', {}, 'reason_tr', {}, 'reason_en', {}, 'source_tr', {}, 'source_en', {}, 'source_url', {});
A = gbd.arch.parts(res);
if isempty(A.arch)
    return
end
none = {'', ''};
geometry = [say('maintlimits_source_speed'), {''}];
race = [say('maintlimits_source_race'), {['https://www.schaeffler.com/remotemedien/media/_shared_media/' ...
    '08_media_library/01_publications/schaeffler_2/technicalpaper_1/download_1/vibration_analysis_en_en.pdf']}];
for x = A.shafts
    mean = say('maintlimits_mean_shaft');
    if strcmp(x.key, 'prop')
        mean = say('maintlimits_mean_prop');
    end
    F(end + 1) = row(['shaft_' x.key], 'shaft', {x.label_tr, x.label_en}, abs(x.n) / 60, [], mean, none, geometry); %#ok<AGROW>
end
for m = A.meshes(cellfun(@isempty, {A.meshes.tag}))
    n1 = abs(m.n1) / 60;
    F(end + 1) = row(['mesh_' m.key], 'mesh', {m.label_tr, m.label_en}, m.z1 * n1, [n1, n1 * m.z1 / m.z2], ...
        say('maintlimits_mean_mesh'), none, geometry); %#ok<AGROW>
end
planetary = [say('maintlimits_source_planetary'), {'https://ntrs.nasa.gov/citations/20030054510'}];
for s = A.planetary
    m = A.meshes(strcmp({A.meshes.entry}, s.key) & strcmp({A.meshes.tag}, 'pr'));
    f = m.z1 * abs(m.n1) / 60;              % the planet against the carrier
    pass = s.N * f / s.zr;
    mean = say('maintlimits_mean_planetary');
    if mod(s.zr, s.N) ~= 0
        mean = strcat(mean, {' '}, say('maintlimits_mean_weak', s.zr, s.N));
    end
    label = {s.label_tr, s.label_en};
    no = erase(s.key, 'stage');
    F(end + 1) = row(['mesh_' s.key], 'mesh', label, f, pass, mean, none, planetary); %#ok<AGROW>
    F(end + 1) = row(['pass_' s.key], 'planet_pass', say('maintlimits_label_pass', no), pass, [], ...
        say('maintlimits_mean_pass'), none, planetary); %#ok<AGROW>
    turn = f / s.zp;
    F(end + 1) = row(['planet_' s.key], 'planet', say('maintlimits_label_planet', no), turn, [], ...
        say('maintlimits_mean_planet'), none, geometry); %#ok<AGROW>
    if strcmp(s.bearing, 'roller')
        b = s.ref.brg;
        q = b.D_w / b.D_pw;
        hz = turn * [b.Z / 2 * (1 - q), b.Z / 2 * (1 + q), (1 - q^2) / (2 * q), (1 + q) / 2];
        ids = {'outer', 'inner', 'roller', 'cage'};
        for k = 1:4
            F(end + 1) = row(sprintf('planet_%s_%s', ids{k}, s.key), 'planet_bearing', ...
                say(['maintlimits_label_race_' ids{k}], no), hz(k), [], say(['maintlimits_mean_race_' ids{k}]), ...
                none, race); %#ok<AGROW>
        end
    end
end
positions = {};
if ~isempty(brg)
    positions = {brg.position};
end
for b = A.bearings
    if b.ref.C_req == 0
        continue
    end
    at = regexprep(b.key, {'^inp_', '_QJ$'}, {'pinion_', '_qj'});
    k = find(strcmp(positions, at) | strcmp(positions, regexprep(at, '_(in|out)$', '')), 1, 'last');
    reason = say('maintlimits_race_not_chosen');
    if ~isempty(k)
        reason = say('maintlimits_race_unknown', brg(k).designation);
    end
    F(end + 1) = row(['bearing_' b.key], 'bearing', {b.label_tr, b.label_en}, NaN, [], ...
        say('maintlimits_mean_bearing'), reason, race); %#ok<AGROW>
end
end

function r = row(id, kind, label, hz, side, mean, reason, source)
r = struct('id', id, 'kind', kind, 'label_tr', label{1}, 'label_en', label{2}, 'hz', hz, 'side_hz', side, ...
    'mean_tr', mean{1}, 'mean_en', mean{2}, 'reason_tr', reason{1}, 'reason_en', reason{2}, ...
    'source_tr', source{1}, 'source_en', source{2}, 'source_url', source{3});
end
