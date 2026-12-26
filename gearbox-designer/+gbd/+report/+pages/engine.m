function [B, D] = engine(values, sources, conflicts, whole)
%ENGINE The report and the data of the inputs of a design.
%   [B, D] = gbd.report.pages.engine(values, sources, conflicts, whole) for the values and
%   sources of the parameters (gbd.params.Registry), the number of conflicts between them and
%   whether every input a design needs is there.

if conflicts > 0
    lead = say('engine_lead_conflict', conflicts);
    state = 'finding';
elseif ~whole
    lead = say('engine_lead_missing');
    state = 'not_evaluated';
else
    lead = say('engine_lead_good');
    state = 'pass';
end
B = start('design.engine', lead, state, {say('engine_purpose_1'), say('engine_purpose_2')});
[b, D, rest] = inputRows(values, sources, 'engine_inputs');
B = gbd.report.doc.add(B, 'inputs', b);
B = gbd.report.doc.add(B, 'appendix', rest);
B = gbd.report.doc.add(B, 'results', paragraph('engine_results'));
B = gbd.report.doc.add(B, 'limits', paragraph('engine_limits'));
end
