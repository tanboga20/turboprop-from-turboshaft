function Y = story(in, out)
%STORY What the special cases calculation does, step by step, for its report.
%   Y = gbd.calc.special.story(in, out) for the inputs in and their result out
%   (gbd.calc.special.compute), with the fields of gbd.calc.tell. The texts:
%   data/strings/storyspecial.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id));
value = @(id) out.rows(strcmp(ids, id)).value;
short = @(id) gbd.calc.shared.short(value(id));
s = gbd.calc.step();
if has('prop_fault_1')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text', in.kprop));
    s(end + 1) = gbd.calc.step(none, say('1_result', short('prop_fault_1'), in.kult));
end
if has('overtorque_1')
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text', gbd.calc.shared.short(in.kover), in.tover_min));
end
if has('carrier_stress_1')
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text', short('carrier_stress_1')));
end
if has('n_yield')
    s(end + 1) = gbd.calc.step(say('4_title'), say('4_text', short('n_yield')));
end
if has('planet_out_1')
    s(end + 1) = gbd.calc.step(say('5_title'), say('5_text'));
end
if has('dry_mid')
    s(end + 1) = gbd.calc.step(say('6_title'), say('6_text', in.dry_pct));
    whole = @(id) gbd.calc.special.minutes(value(id));
    s(end + 1) = gbd.calc.step(none, say('6_result', whole('dry_slow'), whole('dry_mid'), whole('oil_loss')));
    first = out.rows(strcmp(ids, 'dry_slow'));      % what fails first in the longest run
    s(end + 1) = gbd.calc.step(none, {first.method_tr, first.method_en});
    if has('SF_hot')
        s(end + 1) = gbd.calc.step(none, say('6_after', short('SF_hot'), short('SH_hot')));
    end
end

t = say('lead_none');
if strcmp(out.headline.state, 'pass')
    t = say('lead_good');
elseif strcmp(out.headline.state, 'finding')
    t = say('lead_bad');
end
unused = {};
if ~has('dry_mid')
    unused = {'dry_pct'};
end
Y = gbd.calc.tell('storyspecial', t, s, {'prop_fault', 'prop'; 'prop_fault_ultimate', 'ultimate'; 'overtorque', 'overtorque'
    'carrier_stress', 'carrier'; 'overspeed', 'overspeed'; 'planet_out', 'planet'; 'oil_loss', 'dry'}, unused);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storyspecial_' key], varargin{:});
end
