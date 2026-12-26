function t = shaftName(B, w)
%SHAFTNAME A shaft of the accessory gearbox in words, {Turkish, English}.
%   t = gbd.agb.shaftName(B, w) for a shaft w of B.W.shafts of a gbd.agb.run result B: 'Drive
%   shaft', the name of the accessory the shaft turns, or 'Idler shaft 2'.

if strcmp(w.name, 'drive')
    t = gbd.calc.shared.say('agbstep_drive');
elseif w.acc > 0
    t = {B.duties(w.acc).name_tr, B.duties(w.acc).name_en};
else
    t = gbd.calc.shared.say('agbstep_idler');
    k = extractAfter(w.name, 'idler_');
    t = {[t{1} ' ' k], [t{2} ' ' k]};
end
end
