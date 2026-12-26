function f = finding(code, varargin)
%FINDING A finding of a part plan, its text in both languages.
%   f = gbd.cad.plan.finding(code, arg1, ...): code, msg_tr and msg_en, the dictionary row
%   cadplan_<code> filled with the arguments (gbd.calc.shared.say).

msg = gbd.calc.shared.say(['cadplan_' code], varargin{:});
f = struct('code', code, 'msg_tr', msg{1}, 'msg_en', msg{2});
end
