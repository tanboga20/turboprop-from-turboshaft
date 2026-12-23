function rows = ratingRows(in)
%RATINGROWS Input rows of the simplified ISO 6336 rating that every stage shares.
%   rows = ratingRows(in): the factors of rgb_inputs.f, the static life factors, the
%   fatigue limits and the safety criteria, with their sources (nx4 cell). The limits
%   are those of the gear_steel grade (gbd.arch.gearSteels): sigma_Flim of grade MQ is
%   the value of rgb_inputs and cites it; that of another grade cites the grade, ISO
%   6336-5:2016, case-carburised steel (a note the dictionary translates, srcnote_35).

rows = {
    'K_A',      in.f.KA,       '–',     ['varsayım: rgb_inputs.f.KA (' gbd.ui.str('srcnote_7', 'tr') ')']
    'K_v',      in.f.Kv,       '–',     'varsayım: rgb_inputs.f.Kv'
    'K_Hβ',     in.f.KHb,      '–',     chosenSource(in, 'varsayım: rgb_inputs.f.KHb')
    'K_Hα',     in.f.KHa,      '–',     'varsayım: rgb_inputs.f.KHa'
    'Z_E',      in.f.ZE,       '√MPa',  'varsayım: rgb_inputs.f.ZE'
    'Z_LvR',    in.f.ZLvR,     '–',     'varsayım: rgb_inputs.f.ZLvR'
    'Z_NT',     in.f.ZNT,      '–',     'varsayım: rgb_inputs.f.ZNT'
    'Y_NT',     in.f.YNT,      '–',     'varsayım: rgb_inputs.f.YNT'
    'Z_NT,st',  in.ZNT_static, '–',     ['varsayım: rgb_inputs.ZNT_static (' gbd.ui.str('srcnote_4', 'tr') ')']
    'Y_NT,st',  in.YNT_static, '–',     ['varsayım: rgb_inputs.YNT_static (' gbd.ui.str('srcnote_4', 'tr') ')']
    'σ_Hlim',   in.f.sHlim1,   'MPa',   'parametre: gear_steel'
    'σ_Flim',   in.f.sFlim1,   'MPa',   flimSource(in)
    'S_H,min',  in.SH_min,     '–',     'parametre: SH_min'
    'S_F,min',  in.SF_min,     '–',     'parametre: SF_min'
    };
end

function s = flimSource(in)
% The source of sigma_Flim: rgb_inputs for grade MQ (its value), the grade otherwise.
s = 'varsayım: rgb_inputs.f.sFlim1';
grade = steelGrade(in);
if ~isempty(grade) && ~strcmp(grade, 'MQ')
    s = ['parametre: gear_steel (' sprintf('ISO 6336-5:2016, sementasyon çeliği, kalite sınıfı %s', grade) ')'];
end
end
