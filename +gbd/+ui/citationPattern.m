function p = citationPattern()
%CITATIONPATTERN The regular expression of a file citation in a text a reader sees.
%   p = gbd.ui.citationPattern() matches a reference to a file, which a text keeps as
%   written (in code font where it is HTML, gbd.ui.prose), as no symbol and no id:
%     - a file with its extension, optionally its folder and its lines: rgb_layout.m:48,
%       calc/rgb_sizing/iso6336_lite.m:49-51, docs/final_report_tr.pdf;
%     - a script of the earlier project turboprop-from-turboshaft (calc/rgb_sizing, kept
%       in the folder legacy/rgb_sizing) by its name, optionally a field of it or a call
%       of it: rgb_search, tooth_sets, rgb_inputs.s0_min, rgb_inputs.f.KA,
%       rgb_mass('gear2').
%   A Turkish suffix after an apostrophe (tooth_sets'in, rgb_layout.m'deki) is not part
%   of the citation. The guard of the tests (notationLeaks) leaves the citations out.

scripts = {'bearing_req', 'critical_speed', 'gear_geometry', 'iso6336_lite', 'planet_bearing', ...
    'planet_stage', 'rgb_inputs', 'rgb_layout', 'rgb_mass', 'rgb_search', 'run_rgb_sizing', ...
    'shaft_check', 'size_shaft', 'size_stage1', 'size_stage2', 'test_rgb_sizing', 'tooth_sets', ...
    'tooth_set_check'};
p = ['(?<![\w./-])([\w./-]*\w\.(m|pdf|csv|json)(:\d+(-\d+)?)?|(' strjoin(scripts, '|') ')' ...
    '(\.[A-Za-z]\w*)*(\(''[^'']*''\))?)(?![\w])'];
end
