function t = designText(res)
%DESIGNTEXT A design in one line, {tr, en}: its architecture and its mass.

t = gbd.calc.shared.say('accept_design_text', res.arch, round(gbd.arch.massOf(res.R.best), 2));
end
