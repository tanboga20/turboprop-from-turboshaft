function f = finding(code, varargin)
%FINDING A finding of the layout of the oil system, its text in both languages.
%   f = gbd.cad.oil.finding(code, arg1, ...): code, msg_tr and msg_en, the dictionary row
%   cadoil_<code> filled with the arguments (gbd.calc.shared.say).

msg = gbd.calc.shared.say(['cadoil_' code], varargin{:});
f = struct('code', code, 'msg_tr', msg{1}, 'msg_en', msg{2});
end
