function A02_CIRFA_full_data(projectRoot)
% Import CIRFA22 density, salinity and temperature profiles; derive sea-ice
% properties with the SUDARCO/Svalbard equations where inputs are available.
% Raw files remain unchanged. Output tables go to processed/.
% Exact workbook sources and unresolved discrepancies: core_metadata.csv.
if nargin < 1 || isempty(projectRoot)
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
rawDir = fullfile(projectRoot,'data','raw','cores');
buoyDir = fullfile(projectRoot,'data','raw','SIMBA');
outputDir = fullfile(projectRoot,'processed');
if ~isfolder(outputDir), mkdir(outputDir); end
metaFile = fullfile(projectRoot,'metadata','core_metadata.csv');
opts = detectImportOptions(metaFile,'TextType','string');
nums = {'core_id','lat_degN','lon_degE','density_first_row','density_last_row', ...
    'temperature_first_row','temperature_last_row','buoy_index','simba_profile_index','simba_delay_hours'};
opts = setvartype(opts,nums,'double');
opts = setvartype(opts,setdiff(opts.VariableNames,nums),'string');
M = readtable(metaFile,opts);
for k=1:width(M)
    name=M.Properties.VariableNames{k};
    if isstring(M.(name)), v=M.(name); v(ismissing(v))=""; M.(name)=v; end
end
assert(height(M)==11,'Expected 11 CIRFA cores.');
simbaFile=fullfile(outputDir,'CIRFA_SIMBA_export.mat');
assert(isfile(simbaFile),'Run A01_CIRFA_SIMBA first.');
S=load(simbaFile,'t_T','T','z','fb_int','d_int','sn_int');
Summary_CIRFA = table; Sections_CIRFA = table; TemperatureProfiles_CIRFA = table;
SIMBA_profile_audit = table;
reportThickness = [.97;.94;.67;NaN;NaN;NaN;1.90;NaN;.84;4.40;2.20];
for i=1:height(M)
    m=M(i,:); core=m.core; file=fullfile(rawDir,m.density_file); ds=m.density_sheet;
    % Resolve the exact workbook sheet name (FMI0705 has a trailing space).
    sh=sheetnames(file); match=find(strip(sh)==strip(ds));
    assert(numel(match)==1,'Density sheet not uniquely identified for %s.',core);
    ds=sh(match); m.density_sheet=ds;
    first=m.density_first_row; last=m.density_last_row; r=(first:last)';
    standard = ds=="Density Core";
    salCol=10; if ~standard, salCol=6; end
    C=readcell(file,'Sheet',ds,'Range',sprintf('A%d:J%d',first,last));
    top=colnum(C(:,1))/100; bot=colnum(C(:,2))/100;
    rho=1000*colnum(C(:,8)); sal=colnum(C(:,salCol)); mid=(top+bot)/2;
    assert(all(isfinite(top)&isfinite(bot)&isfinite(rho)&bot>top), ...
        'Unexpected density section in %s.',core);
    hi=NaN; hs=NaN; hd=NaN; fb=NaN; Tlab=NaN; calT=NaN;
    hsDensity=NaN; hsSalinity=NaN; hsReport=NaN;
    hiT=NaN; hsT=NaN; hchain=NaN; schain=NaN; ztop=NaN; zbot=NaN; zsnow=NaN;
    if standard
        g=colnum(readcell(file,'Sheet',ds,'Range','B10:B13'));
        hsDensity=g(1)/100; hs=hsDensity; hi=g(2)/100; hd=g(3)/100; fb=g(4)/100;
        if core=="045 Site 8", Tlab=cellnum(readcell(file,'Sheet',ds,'Range','G7'));
        else, Tlab=cellnum(readcell(file,'Sheet',ds,'Range','H12')); end
    else
        head=readcell(file,'Sheet',ds,'Range','A1:A25');
        for h=1:numel(head)
            if ischar(head{h}) || isstring(head{h})
                if contains(string(head{h}),"Density calibration")
                    token=regexp(char(string(head{h})),'@\s*(-?[\d.]+)','tokens','once');
                    if ~isempty(token), calT=str2double(token{1}); end
                end
            end
        end
    end
    % Compact sheets report the paraffin density calibration temperature.
    % Use as a proxy for weighing temperature, pending provider confirmation.
    if ~standard && isfinite(calT)
        Tlab=calT;
    end
    if standard
        labBasis="reported weighing temperature";
    elseif isfinite(calT)
        labBasis="paraffin calibration temperature (assumed weighing temperature)";
    else
        labBasis="missing";
    end
    depth=zeros(0,1); T=zeros(0,1); trow=zeros(0,1); sensor=zeros(0,1); zchain=zeros(0,1);
    b=m.buoy_index; selected=NaN;
    if m.temperature_first_row>0
        tr=(m.temperature_first_row:m.temperature_last_row)';
        C=readcell(file,'Sheet','Temperature Core','Range',sprintf('A%d:B%d',tr(1),tr(end)));
        depth=colnum(C(:,1))/100; T=colnum(C(:,2)); ok=isfinite(depth)&isfinite(T);
        depth=depth(ok); T=T(ok); trow=tr(ok); sensor=nan(size(T)); zchain=nan(size(T));
        g=colnum(readcell(file,'Sheet','Temperature Core','Range','E16:E17'));
        hiT=g(1)/100; hsT=g(2)/100;
    elseif b>0
        % The original script uses z=0:-0.02:-4.78 (negative down),
        % fb_int = snow/ice interface and d_int = ice/water interface.
        % Use time-varying manually picked interfaces reconstructed from raw data.
        tt=S.t_T{b}(:); tt.TimeZone='UTC'; z=S.z{b}(:);
        if strlength(m.site_time_utc)>0
            ref=datetime(m.site_time_utc,'InputFormat',"yyyy-MM-dd'T'HH:mm:ss",'TimeZone','UTC');
            m.simba_reference_basis="reported deployment time"; % report Table 2.7.1
        else
            ref=tt(1); % exact deployment time missing; conservative proxy
            m.simba_reference_basis="first retained post-deployment profile (conservative proxy)";
        end
        selected=find(tt>=ref+days(1),1,'first');
        assert(~isempty(selected),'No post-delay SIMBA profile for %s.',core);
        m.simba_profile_index=selected;
        ztop=S.fb_int{b}(selected); zbot=S.d_int{b}(selected); zsnow=S.sn_int{b}(selected);
        hchain=ztop-zbot; schain=zsnow-ztop;
        assert(zsnow>=ztop && ztop>zbot,'Invalid SIMBA interfaces.');
        tp=S.T{b}(selected,:)'; mask=z<ztop & z>zbot & isfinite(tp);
        depth=ztop-z(mask); T=tp(mask); sensor=find(mask)-1; zchain=z(mask); trow=nan(size(T));
        m.temperature_sheet="A01 mode-10 export; metadata/interfaces.mat";
        m.temperature_time_utc=iso(tt(selected));
        m.simba_reference_time_utc=iso(ref);
        m.simba_first_retained_time_utc=iso(tt(1));
        m.simba_delay_hours=hours(tt(selected)-ref);
        assert(m.simba_delay_hours>=24 && all(depth>0 & depth<hchain),'Invalid ice-only selection.');
        if b==1 || b==3
            card=1+(b==1);
            g=colnum(readcell(fullfile(buoyDir,sprintf('SIMBA_%d.xlsx',card)),'Sheet','Sheet1','Range','C9:C12'));
            hi=g(1)/100; hs=g(2)/100; fb=g(4)/100; hd=hi-fb;
        end
        for j=1:numel(tt)
            s=S.fb_int{b}(j); d=S.d_int{b}(j); sn=S.sn_int{b}(j); tnow=S.T{b}(j,:)';
            good=z<s & z>d & isfinite(tnow);
            a=table(core,j,iso(tt(j)),hours(tt(j)-ref),s,d,sn,s-d,sn-s,sum(good), ...
                mean(tnow(good),'omitnan'),double(j==selected),'VariableNames', ...
                {'buoy','profile','time_utc','hours_since_reference','ice_surface_chain_m', ...
                'ice_bottom_chain_m','snow_surface_chain_m','ice_thickness_m','snow_thickness_m', ...
                'n_ice_sensors','mean_temperature_C','selected'});
            SIMBA_profile_audit=[SIMBA_profile_audit;a]; %#ok<AGROW>
        end
    end
    if core=="047 Site 10", hs=hsT; hsReport=.155; end
    if core=="045 Site 8"
        hsSalinity=cellnum(readcell(file,'Sheet','Salinity Core','Range','B14'))/100;
        hsReport=.89; hs=NaN; % conflict is unresolved, not a missing value to impute
    end
    % Keep measured geometry separate from interface-derived estimates.
    hiUse=hi; hsUse=hs; basis="measured";
    if isnan(hi), hiUse=hchain; basis="missing"; end
    if isnan(hs), hsUse=schain; end
    if b==4, basis="SIMBA delayed interface estimate"; end
    % Match to section midpoints in metres below the snow/ice interface.
    % No extrapolation beyond the valid temperature observations. This is
    % intentionally stricter than the legacy SUDARCO/Svalbard export.
    Tmatched=nan(size(rho));
    if numel(depth)>=2
        [depthSort,ii]=sort(depth); assert(numel(unique(depthSort))==numel(depthSort));
        Tmatched=interp1(depthSort,min(-0.1,T(ii)),mid,'linear',NaN);
    end
    n=numel(rho); p=@(v) repmat(v,n,1);
    status=repmat("temperature unavailable",n,1);
    if ~isempty(T), status(:)="outside measured temperature depths"; end
    status(isfinite(Tmatched))="interpolated within measured profile";
    beyond=nan(n,1); beyondSIMBA=nan(n,1);
    if isfinite(hi), beyond=double(bot>hi+1e-9); end
    if isfinite(hchain), beyondSIMBA=double(bot>hchain+1e-9); end
    overlap=zeros(n,1);
    for k=1:n
        overlap(k)=any((min(bot,bot(k))-max(top,top(k))>1e-9)&((1:n)'~=k));
    end
    section=table(p(m.core_id),p(core),p(m.dataset),p(m.date),p(m.lat_degN),p(m.lon_degE), ...
        p(m.ice_age),p(m.ice_type),p(m.ice_environment),p(hiUse),p(hd),p(hsUse), ...
        p(m.density_file),p(ds),r,top,bot,mid,rho,sal,p(Tlab),p(calT),Tmatched, ...
        p(m.temperature_source),p(m.temperature_time_utc),status,beyond,overlap,beyondSIMBA, ...
        'VariableNames',{'core_id','core','dataset','date','lat_degN','lon_degE','ice_age', ...
        'ice_type','ice_environment','ice_thickness_m','ice_draft_m','snow_thickness_m', ...
        'source_file','source_sheet','source_row','depth_top_m','depth_bottom_m','depth_mid_m', ...
        'density_lab_kgm3','salinity','temperature_lab_C','density_calibration_temperature_C', ...
        'temperature_C','temperature_source','temperature_time_utc','temperature_match_status', ...
        'section_below_measured_ice','section_overlap','section_below_simba_ice'});
    section.temperature_lab_source=p(labBasis);
    Sections_CIRFA=[Sections_CIRFA;section]; %#ok<AGROW>
    if ~isempty(T)
        q=@(v) repmat(v,numel(T),1); source=m.density_file;
        if b>0, source=m.simba_raw_file; end
        profile=table(q(m.core_id),q(core),q(m.temperature_source),q(m.temperature_time_utc), ...
            depth,T,q(source),q(m.temperature_sheet),trow,q(selected),sensor,zchain,'VariableNames', ...
            {'core_id','core','temperature_source','temperature_time_utc','depth_m','temperature_C', ...
            'source_file','source_sheet','source_row','simba_profile_index','simba_sensor_index_0based','simba_chain_coordinate_m'});
        TemperatureProfiles_CIRFA=[TemperatureProfiles_CIRFA;profile]; %#ok<AGROW>
    end
    c=m; c.ice_thickness_measured_m=hi; c.snow_thickness_measured_m=hs; c.freeboard_m=fb; c.ice_draft_m=hd;
    c.ice_thickness_m=hiUse; c.snow_thickness_m=hsUse; c.geometry_basis=basis;
    c.report_site_thickness_m=reportThickness(i); c.density_profile_end_m=max(bot);
    c.temperature_core_thickness_m=hiT; c.temperature_core_snow_m=hsT;
    c.snow_density_sheet_m=hsDensity; c.snow_salinity_sheet_m=hsSalinity; c.snow_report_m=hsReport;
    c.simba_ice_surface_chain_m=ztop; c.simba_ice_bottom_chain_m=zbot; c.simba_snow_surface_chain_m=zsnow;
    c.simba_ice_thickness_m=hchain; c.simba_snow_thickness_m=schain;
    c.temperature_lab_C=Tlab; c.density_calibration_temperature_C=calT;
    c.temperature_lab_source=labBasis;
    c.n_density_sections=n; c.n_salinity_sections=sum(isfinite(sal)); c.n_temperature_points=numel(T);
    c.n_matched_temperature_sections=sum(isfinite(Tmatched)); c.density_lab_kgm3=mean(rho,'omitnan');
    c.salinity=mean(sal,'omitnan'); c.temperature_profile_mean_C=mean(T,'omitnan');
    c.temperature_C=mean(Tmatched,'omitnan');
    c.complete_predictors=double(all(isfinite([hiUse hsUse c.temperature_C])));
    Summary_CIRFA=[Summary_CIRFA;c]; %#ok<AGROW>
end
if height(Sections_CIRFA)~=329 || height(TemperatureProfiles_CIRFA)~=386 || ...
        sum(isfinite(Sections_CIRFA.temperature_C))~=252 || sum(Summary_CIRFA.complete_predictors)~=9
    warning('Counts differ from the initial reviewed data; check any intentional source/metadata updates.');
end
% Add legacy-schema properties using the same numerical equations and
% complete-input rule as A01_SUDARCO_full_data.m. Compact sheets use
% the recorded paraffin calibration temperature as a documented proxy.
Sections_CIRFA = add_properties(Sections_CIRFA);
propNames = {'brine_volume','gas_volume_lab','gas_volume_connected', ...
    'gas_volume_disconnected','density_insitu_connected_kgm3', ...
    'density_insitu_disconnected_kgm3'};
for j=1:numel(propNames)
    v=propNames{j};
    vals=Sections_CIRFA.(v); bulk=nan(height(Summary_CIRFA),1);
    for i=1:height(Summary_CIRFA)
        idx=Sections_CIRFA.core_id==Summary_CIRFA.core_id(i);
        bulk(i)=mean(vals(idx),'omitnan');
    end
    Summary_CIRFA.(v)=bulk;
end
% Count sections with the required inputs, independently of any derived
% value being screened by the legacy equations (e.g. brine fraction >0.4).
Summary_CIRFA.n_sections_derived=nan(height(Summary_CIRFA),1);
for i=1:height(Summary_CIRFA)
    idx=Sections_CIRFA.core_id==Summary_CIRFA.core_id(i);
    Summary_CIRFA.n_sections_derived(i)=sum(idx & Sections_CIRFA.derived_inputs_available);
end
Summary_CIRFA.file=Summary_CIRFA.density_file;
Sections_CIRFA.file=Sections_CIRFA.source_file;
% Keep date as the calendar day; exact known times are stored separately.
Summary_CIRFA.date=datetime(Summary_CIRFA.date,'InputFormat','yyyy-MM-dd');
Sections_CIRFA.date=datetime(Sections_CIRFA.date,'InputFormat','yyyy-MM-dd');
Summary_CIRFA=sortrows(Summary_CIRFA,'core_id');
Sections_CIRFA=sortrows(Sections_CIRFA,{'core_id','source_row'});
assert(isequal(unique(Sections_CIRFA.core_id),Summary_CIRFA.core_id));
save(fullfile(outputDir,'Summary_CIRFA.mat'),'Summary_CIRFA');
save(fullfile(outputDir,'Sections_CIRFA.mat'),'Sections_CIRFA');
save(fullfile(outputDir,'TemperatureProfiles_CIRFA.mat'),'TemperatureProfiles_CIRFA','SIMBA_profile_audit');
disp(Summary_CIRFA(:,{'core','ice_thickness_m','snow_thickness_m','density_lab_kgm3', ...
    'salinity','temperature_C','n_matched_temperature_sections','n_sections_derived'}));
fprintf('Saved %d cores, %d sections and %d native temperatures to %s\n', ...
    height(Summary_CIRFA),height(Sections_CIRFA),height(TemperatureProfiles_CIRFA),outputDir);
fprintf('Derived-property inputs available for %d sections.\n',sum(Sections_CIRFA.derived_inputs_available));
end

function x=cellnum(v)
if iscell(v), v=v{1}; end
if isnumeric(v) && isscalar(v), x=double(v);
elseif ischar(v) || (isstring(v)&&isscalar(v)), x=str2double(string(v));
else, x=NaN; end
end
function x=colnum(v)
x=cellfun(@cellnum,v); x=x(:);
end
function s=iso(t)
s=string(t,"yyyy-MM-dd'T'HH:mm:ss");
end
function A=add_properties(A)
% Same equations as A01_SUDARCO_full_data.m and A02_Svalbard_full_data.m.
% The in-situ temperature itself remains available even when Tlab is missing.
vars={'brine_volume','gas_volume_lab','gas_volume_connected', ...
    'gas_volume_disconnected','density_insitu_connected_kgm3', ...
    'density_insitu_disconnected_kgm3'};
for j=1:numel(vars), A.(vars{j})=nan(height(A),1); end
idxR=isfinite(A.temperature_C)&isfinite(A.temperature_lab_C)& ...
    isfinite(A.salinity)&isfinite(A.density_lab_kgm3);
A.derived_inputs_available=idxR;
TlabR=A.temperature_lab_C(idxR); Ti=A.temperature_C(idxR);
Si=A.salinity(idxR); rho_lab=A.density_lab_kgm3(idxR);
if ~any(idxR), return; end
    [F1_pr,F2_pr] = F1F2_seaice(TlabR);
    [F1_i,F2_i] = F1F2_seaice(Ti);

    rhoi_pr = 917 - 0.1403*TlabR;
    rhoi_i = 917 - 0.1403*Ti;

    vb_pr = rho_lab .* Si ./ F1_pr;

    vg_pr = max(0, ...
        1 - rho_lab .* ...
        (F1_pr - rhoi_pr .* Si/1000 .* F2_pr) ./ ...
        (rhoi_pr .* F1_pr));

    F3_pr = rhoi_pr .* Si/1000 ./ ...
        (F1_pr - rhoi_pr .* Si/1000 .* F2_pr);

    F3_i = rhoi_i .* Si/1000 ./ ...
        (F1_i - rhoi_i .* Si/1000 .* F2_i);

    vb_raw = vb_pr .* F1_pr ./ F1_i / 1000;

    vb_export = vb_raw;
    vb_export(vb_export > 0.4 | vb_export < 0) = NaN;

    vb_calc = vb_raw;
    vb_calc(vb_calc > 0.4 | vb_calc < 0) = 0.4;

    volumeRatio = ...
        (rhoi_i ./ rhoi_pr) .* ...
        (F3_pr ./ F3_i) .* ...
        (F1_pr ./ F1_i);

    idx0 = Si == 0;
    volumeRatio(idx0) = 1;

    vg_conn = max(0, ...
        1 - (1 - vg_pr) .* volumeRatio);

    vg_disc = vg_pr;

    rho_conn = ...
        (1 - vg_conn) .* rhoi_i .* F1_i ./ ...
        (F1_i - rhoi_i .* Si/1000 .* F2_i);

    rho_disc = ...
        (1 - vg_disc) .* rhoi_i .* F1_i ./ ...
        (F1_i - rhoi_i .* Si/1000 .* F2_i);

    rho_conn(isnan(vb_calc)) = NaN;
    rho_disc(isnan(vb_calc)) = NaN;

A.brine_volume(idxR)=vb_export;
A.gas_volume_lab(idxR)=vg_pr;
A.gas_volume_connected(idxR)=vg_conn;
A.gas_volume_disconnected(idxR)=vg_disc;
A.density_insitu_connected_kgm3(idxR)=rho_conn;
A.density_insitu_disconnected_kgm3(idxR)=rho_disc;
end

function [F1,F2] = F1F2_seaice(T)

F1 = -4.732 - 22.45*T - 0.6397*T.^2 - 0.01074*T.^3;
F2 = 8.903e-2 - 1.763e-2*T - 5.33e-4*T.^2 - 8.801e-6*T.^3;

idxWarm = T > -2;

F1(idxWarm) = -4.1221e-2 - 18.407*T(idxWarm) + ...
    0.58402*T(idxWarm).^2 + 0.21454*T(idxWarm).^3;

F2(idxWarm) = 9.0312e-2 - 0.016111*T(idxWarm) + ...
    1.2291e-4*T(idxWarm).^2 + 1.3603e-4*T(idxWarm).^3;

idxCold = T < -22.9;

F1(idxCold) = 9899 + 1309*T(idxCold) + ...
    55.27*T(idxCold).^2 + 0.7160*T(idxCold).^3;

F2(idxCold) = 8.547 + 1.089*T(idxCold) + ...
    0.04518*T(idxCold).^2 + 5.819e-4*T(idxCold).^3;

end

