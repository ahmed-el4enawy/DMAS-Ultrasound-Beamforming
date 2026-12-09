function [T,dip] = compute_metrics(Bdas,Bdmas,phantom,geom,sllw)
% COMPUTE_METRICS  All image-quality metrics of a DAS and a DMAS image in ONE table.
%   [T,dip] = compute_metrics(Bdas,Bdmas,'A')            Phantom A, targets at 10:10:50 mm
%   [T,dip] = compute_metrics(Bdas,Bdmas,'A',tz)         tz = target depths (mm)
%   T       = compute_metrics(Bdas,Bdmas,'B')            Phantom B, cysts from data/targets_cysts.mat
%   T       = compute_metrics(Bdas,Bdmas,'B',cysts)      cysts: struct array with cx, cz, r (m)
%   ... = compute_metrics(...,sllw)                      sidelobe window |x| <= sllw mm (default 6)
%
% Bdas, Bdmas : B-mode structs from make_bmode (B.env = LINEAR envelope, B.x_mm, B.z_mm).
% Use the SAME settings for both images (same grid, dynamic range, TGC on or off).
%
% T has one row per (target or cyst, method) and the columns
%   Phantom  Target  Method  FWHM_mm  W20_mm  W40_mm  SLL_dB  NF_dB  Peak_dB  CNR  CR_dB
%   Target : depth in mm (Phantom A) or cyst number (Phantom B)
%   FWHM/W20/W40 : main-lobe width at -6 / -20 / -40 dB (width_at); SLL: sidelobe_level_ml
%   NF : noise floor (noise_floor); Peak_dB: envelope peak re the image maximum (peak_amplitude)
%   CNR, CR_dB : cnr and contrast_ratio with the make_roi masks (interior 0.65 r, ring 1.2-1.8 r)
% Columns that do not apply to the phantom are NaN. dip (Phantom A only) is the dip between the
% lateral pair at 30 mm, in dB (more negative = better resolved): dip.DAS, dip.DMAS.
if nargin<3 || isempty(phantom), phantom = 'A'; end
if nargin<4, geom = []; end
if nargin<5 || isempty(sllw), sllw = 6; end
phantom = upper(char(phantom));
B = {Bdas,Bdmas}; meth = ["DAS" "DMAS"];
Ph = strings(0,1); Tg = zeros(0,1); Me = strings(0,1); M = zeros(0,8);
dip = struct('DAS',NaN,'DMAS',NaN);
switch phantom
    case 'A'
        if isempty(geom), geom = [10 20 30 40 50]; end
        tz = geom(:).';
        amp = cell(1,2);
        for m = 1:2, amp{m} = peak_amplitude(B{m},tz); dip.(char(meth(m))) = pair_dip(B{m}); end
        for k = 1:numel(tz)
            for m = 1:2
                b = B{m};
                [p,xp] = lateral_profile(b.env,b.x_mm,b.z_mm,tz(k),0);
                w = abs(xp) <= sllw;
                M(end+1,:) = [fwhm(xp,p), width_at(xp,p,-20), width_at(xp,p,-40), ...
                              sidelobe_level_ml(xp(w),p(w)), noise_floor(xp,p,0), ...
                              20*log10(amp{m}(k)), NaN, NaN]; %#ok<AGROW>
                Ph(end+1,1) = "A"; Tg(end+1,1) = tz(k); Me(end+1,1) = meth(m); %#ok<AGROW>
            end
        end
    case 'B'
        if isempty(geom)
            S = load(proj_path('data','targets_cysts.mat'),'cysts'); geom = S.cysts;
        end
        for k = 1:numel(geom)
            for m = 1:2
                b = B{m};
                [inM,bgM] = make_roi(b.x_mm,b.z_mm,geom(k).cx*1e3,geom(k).cz*1e3,geom(k).r*1e3);
                M(end+1,:) = [NaN NaN NaN NaN NaN NaN cnr(b.env,inM,bgM) contrast_ratio(b.env,inM,bgM)]; %#ok<AGROW>
                Ph(end+1,1) = "B"; Tg(end+1,1) = k; Me(end+1,1) = meth(m); %#ok<AGROW>
            end
        end
    otherwise
        error('compute_metrics: phantom must be ''A'' or ''B''.');
end
T = [table(Ph,Tg,Me,'VariableNames',{'Phantom','Target','Method'}), ...
     array2table(M,'VariableNames',{'FWHM_mm','W20_mm','W40_mm','SLL_dB','NF_dB','Peak_dB','CNR','CR_dB'})];
end

function d = pair_dip(b)
% Dip between the two peaks of the lateral pair (x = 8 and 10 mm, z = 30 mm), as in Stage 2 and 3.
[p,xp] = lateral_profile(b.env,b.x_mm,b.z_mm,30,8,1.5,1.0);
pa = max(p(abs(xp-8)<=0.7)); pb = max(p(abs(xp-10)<=0.7));
d = 20*log10(min(p(xp>8 & xp<10))/min(pa,pb));
end
