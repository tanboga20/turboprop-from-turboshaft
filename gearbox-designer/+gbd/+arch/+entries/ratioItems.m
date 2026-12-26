function item = ratioItems(stages)
%RATIOITEMS The guide item of the ratios of the selected design in the selection entry.
%   item = gbd.arch.entries.ratioItems(stages)
%
%   The selection entry (gbd.arch.entries.select) shows how the tooth counts of the
%   selected design give its overall ratio i and its ratio error Δi/i against the target
%   i_target. stages is a struct array, one element per stage in the order of the power
%   flow, each with kind 'parallel' or 'planetary', the symbols of its rows and u, the
%   symbol of its ratio:
%     parallel   z1, z2 (the pinion and the gear): u = z2/z1
%     planetary  zs, zp, zr (sun, planet, ring; fixed ring, carrier output):
%                zr = zs + 2·zp, u = 1 + zr/zs
%   A design of one stage names its ratio i (u = 'i'); with more stages i is the product
%   of their ratios. item is an item of gbd.trace.guideCalc: the ring tooth counts first,
%   then the stage ratios, the overall ratio and Δi/i = 100·|i/i_target − 1|, the size
%   of the ratio error as every step writes it (its sign in words in the label: i against
%   i_target), the numbers from the rows of the entry. gbd.arch.m0.run, gbd.arch.m1.run and gbd.arch.m4.run give
%   it in txt.guide.

item = {['Seçilen tasarımın oranları. Oran hatası (Δi/i), oranın gereken orandan yüzde kaç saptığını gösterir. Oranın ' ...
    'gerekenden büyük mü küçük mü olduğu i ile i_target karşılaştırılınca görülür.'], ['The ratios of the selected ' ...
    'design. The ratio error (Δi/i) shows by how many percent the ratio is off the one needed. Comparing i with ' ...
    'i_target shows whether it is above or below.']};
for s = reshape(stages, 1, [])
    if strcmp(s.kind, 'planetary')
        item{end + 1} = {s.zr, [s.zs ' + 2·' s.zp], @(v) v(s.zs) + 2 * v(s.zp)}; %#ok<AGROW>
    end
end
for s = reshape(stages, 1, [])
    if strcmp(s.kind, 'planetary')
        item{end + 1} = {s.u, ['1 + ' s.zr '/' s.zs], @(v) 1 + v(s.zr) / v(s.zs)}; %#ok<AGROW>
    else
        item{end + 1} = {s.u, [s.z2 '/' s.z1], @(v) v(s.z2) / v(s.z1)}; %#ok<AGROW>
    end
end
u = {stages.u};
if numel(stages) > 1
    item{end + 1} = {'i', strjoin(u, '·'), @(v) prod(cellfun(@(x) v(x), u))};
end
item{end + 1} = {'Δi/i', '100·|i/i_target − 1|', @(v) 100 * abs(v('i') / v('i_target') - 1)};
end
