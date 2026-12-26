function txt = planetaryTexts(opt)
%PLANETARYTEXTS The texts of the trace entry of a planetary stage: title, formula, reference and notes.
%   txt = gbd.arch.entries.planetaryTexts(opt)
%
%   The words of the entry that gbd.arch.entries.planetaryStage builds the tables of,
%   for a planetary stage with a fixed ring and the carrier as output, sized by
%   size_stage2 (planet_stage) and rated by the simplified ISO 6336 of the earlier
%   project. opt names what differs from one stage to another:
%     stage      its index in the names of its quantities, e.g. '2' (F_t2, b_2, psi_2,
%                v_max,2)
%     name_tr, name_en   the name of the stage that begins the title, e.g. 'İkinci
%                kademe (planet)' and 'Second stage (planetary)'
%     sun_n, sun_T   the LaTeX of the speed n_s of the sun and of the sun torque in F_t,
%                e.g. '\frac{n_{out}}{u_1}' and 'T_{design}\,u_1' for a sun driven through
%                a first stage of ratio u_1, 'n_{out}' and 'T_{design}' for a sun the engine
%                output shaft drives
%     sun_tr, sun_en   the sentence of the notes on how the sun is driven ('' for none)
%     speed      true to end the formula with the check v_sp <= v_max. Every new
%                architecture passes true: false exists only to keep the formula of the
%                planetary stage of M1 (its stage2) that the trace fixture of M1 holds, and
%                goes when that fixture is next written again on purpose
%   The notes hold the sentence on the sun alone: the guide of the builder names the two
%   meshes and their gears, the materials, the module, the static check, the speeds and
%   the pitch line speed limit of a spur stage, and that gear_steel chooses both limits of
%   the sun and the planet (gbd.arch.gearSteels). The relations are those of the folder
%   sizing: the speeds and the meshes planet_stage.m:34-64, the static check
%   planet_stage.m:102-111; the module gbd.arch.stage.planetarySize, the ring's Y_FS and the internal
%   mesh iso6336_lite.m:94-126. The builder adds the sentences every stage entry ends with
%   (gbd.arch.entries.planetaryStage). The reference is gbd.arch.entries.gearReference. txt
%   is the struct of gbd.arch.entries.texts.

st = opt.stage;
formula = ['n_s = ' opt.sun_n ',\quad F_{t' st '} = \frac{2000\,' opt.sun_T '}{N\,d_s},\quad ' ...
    'b_' st ' = \lceil \psi_' st ' \min(d_s, d_p) \rceil,\quad \sigma_{H,j} = Z_{H,j} Z_E Z_{\varepsilon,j} ' ...
    'Z_{\beta,j} \sqrt{\frac{F_{t' st '}}{d_{1,j}\,b_' st '}\,\frac{z_{2,j} \pm z_{1,j}}{z_{2,j}}\,' ...
    'K_A K_\gamma K_v K_{H\beta} K_{H\alpha}},\quad S_{H,j} = \min\left(\frac{\sigma_{Hlim,1,j} ' ...
    'Z_{NT} Z_{LvR}}{Z_{B,j}\,\sigma_{H,j}},\ \frac{\sigma_{Hlim,2,j} Z_{NT} Z_{LvR}}' ...
    '{Z_{D,j}\,\sigma_{H,j}}\right),\quad \sigma_{F,k,j} = \frac{F_{t' st '}}{b_' st '\,m}\,Y_{FS,k,j} ' ...
    'Y_{\varepsilon,j} Y_{\beta,j}\,K_A K_\gamma K_v K_{F\beta,j} K_{H\alpha},\quad S_{F,k,j} = ' ...
    '\frac{2\,\sigma_{Flim,k,j} Y_{NT} Y_{M,k,j}}{\sigma_{F,k,j}},\quad g_{post} = ' ...
    'm\left[(z_s + z_p)\sin\frac{\pi}{N} - (z_p + 2)\right] \ge g_{post,min}'];
if opt.speed
    formula = [formula ',\quad v_{sp} \le v_{max,' st '}'];
end
txt = gbd.arch.entries.texts([opt.name_tr ': modül, diş genişliği ve emniyet katsayıları'], ...
    [opt.name_en ': module, face width and safety factors'], formula, ...
    gbd.arch.entries.gearReference('tr'), gbd.arch.entries.gearReference('en'), opt.sun_tr, opt.sun_en);
end
