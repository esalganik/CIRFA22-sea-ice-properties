function A03_CIRFA_export(projectRoot)
% Excel and NetCDF export in the SUDARCO/Svalbard product format.
% Full precision and all source fields are retained in processed/*.mat.
if nargin<1 || isempty(projectRoot), projectRoot=fileparts(fileparts(mfilename('fullpath'))); end
processed=fullfile(projectRoot,'processed');
exportFolder=fullfile(projectRoot,'export');
if ~isfolder(exportFolder), mkdir(exportFolder); end
C=load(fullfile(processed,'Summary_CIRFA.mat'),'Summary_CIRFA'); C=C.Summary_CIRFA;
S=load(fullfile(processed,'Sections_CIRFA.mat'),'Sections_CIRFA'); S=S.Sections_CIRFA;
P=load(fullfile(processed,'TemperatureProfiles_CIRFA.mat'));
assert(isequal(C.core_id,unique(S.core_id)),'Core and section IDs do not agree.');
varInfo = [ ...
    meta("date", "Date/Time", "", "Sampling calendar day (UTC); not an inferred extraction time. See CoreProvenance_CIRFA.csv for known sampling and deployment times.", "time"); ...
    meta("core_id", "Core", "", "Stable CIRFA-specific ice core identifier; use with dataset when merging campaigns", ""); ...
    meta("lat_degN", "Latitude", "degree_north", "Latitude of sampling location", "latitude"); ...
    meta("lon_degE", "Longitude", "degree_east", "Longitude of sampling location", "longitude"); ...
    meta("ice_thickness_m", "Sea ice thickness", "m", "Measured thickness, except FMI0705: delayed SIMBA interface estimate; see provenance", ""); ...
    meta("ice_draft_m", "Sea ice draft", "m", "Sea ice draft; distance from water level to bottom of ice", ""); ...
    meta("snow_thickness_m", "Snow thickness", "m", "Measured snow depth, except FMI0705: delayed SIMBA estimate; Site 10: nearby temperature hole; Site 8 unresolved", "surface_snow_thickness"); ...
    meta("depth_top_m", "Depth top", "m", "Depth of section top below the ice surface, positive downward", "");
    meta("depth_bottom_m", "Depth bottom", "m", "Depth of section bottom below the ice surface, positive downward", "");
    meta("depth_mid_m", "Depth mid", "m", "Depth of section midpoint below the ice surface, positive downward", "");
    meta("temperature_C", "Temperature", "degree_C", "Temperature interpolated to density-section midpoint within observed profile; SIMBA at least 24 h after deployment/reference", "sea_ice_temperature"); ...
    meta("temperature_lab_C", "Temperature, technical", "degree_C", "Reported weighing temperature; compact workbooks use paraffin calibration temperature as a proxy pending confirmation", ""); ...
    meta("salinity", "Salinity", "1e-3", "Sea ice practical salinity (PSS-78)", "sea_ice_salinity"); ...
    meta("brine_volume", "Volume brine", "1", "Brine volume fraction (0 to 0.4), computed where all required measurements are available", ""); ...
    meta("gas_volume_lab", "Volume gas, laboratory", "1", "Gas volume at laboratory temperature", ""); ...
    meta("gas_volume_connected", "Volume gas, connected", "1", "Gas volume assuming connected pores", ""); ...
    meta("gas_volume_disconnected", "Volume gas, disconnected", "1", "Gas volume assuming disconnected pores", ""); ...
    meta("density_lab_kgm3", "Density ice", "kg m-3", "Density of sea ice measured in the lab", ""); ...
    meta("density_insitu_connected_kgm3", "Density ice, connected", "kg m-3", "Sea ice density corrected to in-situ temperature assuming connected pores", ""); ...
    meta("density_insitu_disconnected_kgm3", "Density ice, disconnected", "kg m-3", "Sea ice density corrected to in-situ temperature assuming disconnected pores", ""); ...
    meta("ice_age", "Ice age", "", "Source-reported ice age; uncertain labels preserved; see provenance", ""); ...
    meta("ice_type", "Ice type", "", "Sea ice morphology; unspecified if not documented", ""); ...
    meta("dataset", "Dataset", "", "Dataset name", "") ...
];

sectionInfo=varInfo;
coreNames={'date','core_id','lat_degN','lon_degE','ice_thickness_m','ice_draft_m','temperature_C','temperature_lab_C','salinity','brine_volume','gas_volume_lab','gas_volume_connected','gas_volume_disconnected','density_lab_kgm3','density_insitu_connected_kgm3','density_insitu_disconnected_kgm3','snow_thickness_m','ice_age','ice_type','dataset'};
[ok,loc]=ismember(coreNames,cellstr(varInfo.source_name)); assert(all(ok));
coreInfo=varInfo(loc,:);
coreInfo.comment(coreInfo.source_name=="temperature_C") = ...
    "Arithmetic mean of available section-matched temperatures; not a thickness-weighted or full-coverage mean.";
coreInfo.comment(coreInfo.source_name=="density_lab_kgm3") = ...
    "Arithmetic mean of all measured density sections, independently of temperature availability.";
coreInfo.comment(coreInfo.source_name=="salinity") = "Arithmetic mean of available measured section salinities.";
write_product(C,coreInfo,exportFolder,'ExportCoreData','Core summary','core_average',projectRoot);
write_product(S,sectionInfo,exportFolder,'ExportSectionData','Section data','section_level',projectRoot);
% Supplemental traceability products: full precision, no silent data repair.
provenanceFolder=fullfile(exportFolder,'provenance');
if ~isfolder(provenanceFolder), mkdir(provenanceFolder); end
C.date=string(C.date,'yyyy-MM-dd'); S.date=string(S.date,'yyyy-MM-dd');
writetable(C,fullfile(provenanceFolder,'CoreProvenance_CIRFA.csv'));
writetable(S,fullfile(provenanceFolder,'SectionProvenance_CIRFA.csv'));
writetable(P.TemperatureProfiles_CIRFA,fullfile(provenanceFolder,'TemperatureProfiles_CIRFA.csv'));
writetable(P.SIMBA_profile_audit,fullfile(provenanceFolder,'SIMBA_profile_audit.csv'));
% Detailed metadata for supplemental CSV files.
metaFile=fullfile(projectRoot,'metadata','VariableMetadata.csv');
copyfile(metaFile,fullfile(provenanceFolder,'VariableMetadata.csv'),'f');
fprintf('Exported %d cores and %d sections to %s\n',height(C),height(S),exportFolder);
end

function write_product(A,varInfo,exportFolder,base,sheet,product,projectRoot)
exportNames=cellstr(varInfo.source_name);
assert(all(ismember(exportNames,A.Properties.VariableNames)),'Missing export variable.');
A=A(:,exportNames);
round4=intersect({'lat_degN','lon_degE'},exportNames);
round2=intersect({'temperature_C','temperature_lab_C','salinity','density_lab_kgm3', ...
    'density_insitu_connected_kgm3','density_insitu_disconnected_kgm3', ...
    'ice_thickness_m','ice_draft_m','snow_thickness_m','depth_top_m','depth_bottom_m','depth_mid_m'},exportNames);
round3=intersect({'brine_volume','gas_volume_lab','gas_volume_connected','gas_volume_disconnected'},exportNames);
A{:,round4}=round(A{:,round4},4); A{:,round2}=round(A{:,round2},2); A{:,round3}=round(A{:,round3},3);
xlsxFile=fullfile(exportFolder,[base '.xlsx']); ncFile=fullfile(exportFolder,[base '.nc']);
if isfile(xlsxFile), delete(xlsxFile); end
if isfile(ncFile), delete(ncFile); end
spreadsheetNames=strings(height(varInfo),1);
for i=1:height(varInfo), spreadsheetNames(i)=makeSpreadsheetName(varInfo.name(i),varInfo.unit(i)); end
X=A; X.date=string(X.date,"yyyy-MM-dd'T'HH:mm:ss");
writecell([cellstr(spreadsheetNames)';table2cell(X)],xlsxFile,'Sheet',sheet);
writetable(varInfo,xlsxFile,'Sheet','Variable metadata');
nObs = height(A);

for i = 1:height(varInfo)

    varName = char(varInfo.source_name(i));
    x = A.(varName);

    if isdatetime(x)

        xNum = seconds(x - datetime(1970,1,1,0,0,0));

        nccreate(ncFile,varName, ...
            'Dimensions',{'obs',nObs}, ...
            'Datatype','double')

        ncwrite(ncFile,varName,xNum)
        ncwriteatt(ncFile,varName,'units','seconds since 1970-01-01 00:00:00')
        ncwriteatt(ncFile,varName,'calendar','standard')

    elseif isstring(x) || iscellstr(x) || ischar(x)

        x = string(x);
        writeStringNetcdfVariable(ncFile,varName,x,nObs)

    elseif isnumeric(x) || islogical(x)

        nccreate(ncFile,varName, ...
            'Dimensions',{'obs',nObs}, ...
            'Datatype','double')

        ncwrite(ncFile,varName,double(x))

    else

        x = string(x);
        writeStringNetcdfVariable(ncFile,varName,x,nObs)

    end

    ncwriteatt(ncFile,varName,'long_name',char(varInfo.name(i)))

    if strlength(varInfo.unit(i)) > 0 && ~strcmp(varName,'date')
        ncwriteatt(ncFile,varName,'units',char(varInfo.unit(i)))
    end

    if strlength(varInfo.comment(i)) > 0
        ncwriteatt(ncFile,varName,'comment',char(varInfo.comment(i)))
    end

    if strlength(varInfo.standard_name(i)) > 0
        ncwriteatt(ncFile,varName,'standard_name',char(varInfo.standard_name(i)))
    end
end

if strcmp(product,'core_average')
    titleText='CIRFA22 Arctic Sea-Ice Core-Averaged Temperature, Salinity and Density Dataset';
else
    titleText='CIRFA22 Arctic Sea-Ice Section-Level Temperature, Salinity and Density Dataset';
end
ncwriteatt(ncFile,'/','title',titleText);
ncwriteatt(ncFile,'/','data_product',product);
ncwriteatt(ncFile,'/','project','CIRFA22');
ncwriteatt(ncFile,'/','geospatial_lat_min',min(A.lat_degN));
ncwriteatt(ncFile,'/','geospatial_lat_max',max(A.lat_degN));
ncwriteatt(ncFile,'/','geospatial_lon_min',min(A.lon_degE));
ncwriteatt(ncFile,'/','geospatial_lon_max',max(A.lon_degE));
ncwriteatt(ncFile,'/','geospatial_lat_units','degrees_north');
ncwriteatt(ncFile,'/','geospatial_lon_units','degrees_east');
ncwriteatt(ncFile,'/','source', ...
    'CIRFA22 expedition, RV Kronprins Haakon, April-May 2022');

ncwriteatt(ncFile,'/','repository', ...
    'https://github.com/esalganik/CIRFA22-sea-ice-properties');
% Authorship and contact information.
ncwriteatt(ncFile,'/','creator_name', ...
    ['Janina Osanen, Evgenii Salganik, Polona Itkin, ' ...
     'Jack C. Landy, Johannes Lohse, Dmitry V. Divine, ' ...
     'Catherine Taelman, Mats A. Granskog, Christian Zoelly, ' ...
     'Eduard Khachatrian, Martina Idžanović, Edel Rikardsen, ' ...
     'Marina Durán Moro, Wenkai Guo']);

ncwriteatt(ncFile,'/','contact_name','Dmitry V. Divine');
ncwriteatt(ncFile,'/','contact_email','dmitry.divine@npolar.no');
ncwriteatt(ncFile,'/','institution','Norwegian Polar Institute');

ncwriteatt(ncFile,'/','license','CC BY 4.0');
ncwriteatt(ncFile,'/','license_url', ...
    'https://creativecommons.org/licenses/by/4.0/');

ncwriteatt(ncFile,'/','keywords', ...
    ['Arctic, Greenland, Fram Strait, sea ice, ice core, ' ...
     'salinity, temperature, density, thickness, draft, ' ...
     'brine volume, gas volume, SIMBA']);
% Processing history.
timestampUTC = char(datetime('now','TimeZone','UTC', ...
    'Format',"yyyy-MM-dd'T'HH:mm:ss'Z'"));
ncwriteatt(ncFile,'/','date_created',timestampUTC);

ncwriteatt(ncFile,'/','history', ...
    sprintf(['%s: SIMBA data processed using A01_CIRFA_SIMBA.m; ' ...
    'ice-core measurements processed and temperature profiles matched ' ...
    'using A02_CIRFA_full_data.m; publication dataset generated ' ...
    'using A03_CIRFA_export.m.'],timestampUTC));
ncwriteatt(ncFile,'/','summary',strtrim(fileread(fullfile(projectRoot,'docs','Dataset_abstract.txt'))));
ncwriteatt(ncFile,'/','methods',['Temperature measured from six dedicated cores or extracted from three nearby SIMBAs at least 24 h after deployment/reference. ' ...
    'Only thermistors between manually picked ice interfaces; linear interpolation to density-section midpoints without extrapolation. ' ...
    'Bulk salinity from melted density sections; laboratory density from original hydrostatic weighing calculations. ' ...
    'Compact sheets: paraffin calibration temperature used as proxy for weighing temperature pending confirmation. ' ...
    'Arithmetic core means; derived properties calculated following Cox and Weeks (1983) and Lepparanta and Manninen (1988). ' ...
    'Brine fraction reported in [0,0.4]; matched temperatures capped at -0.1 degree_C.']);
ncwriteatt(ncFile,'/','references',[ ...
    'CIRFA 2022 cruise report, https://doi.org/10.5281/zenodo.7314066; ' ...
    'Cox and Weeks (1983), https://doi.org/10.3189/S0022143000008364; ' ...
    'Lepparanta and Manninen (1988), https://hdl.handle.net/1834/23905; ' ...
    'Pustogvar and Kulyakhtin (2016), https://doi.org/10.1016/j.coldregions.2016.09.001; ' ...
    'Taelman et al. (2026), https://doi.org/10.5194/tc-20-6181-2026']);
ncwriteatt(ncFile,'/','provenance','export/provenance/ (core and section sources, native profiles, SIMBA audit); docs/Processing_notes.md');
fprintf('Saved %s and %s\n',xlsxFile,ncFile);
end

function row = meta(sourceName,name,unit,comment,standardName)

row = table( ...
    string(sourceName), ...
    string(name), ...
    string(unit), ...
    string(comment), ...
    string(standardName), ...
    'VariableNames',{'source_name','name','unit','comment','standard_name'});

end

function spreadsheetName = makeSpreadsheetName(name,unit)

spreadsheetName = string(name);

if strlength(unit) > 0
    spreadsheetName = spreadsheetName + " [" + string(unit) + "]";
end

end

function writeStringNetcdfVariable(ncFile,varName,x,nObs)

x = string(x);
x(ismissing(x)) = "";

maxLen = max(strlength(x));
if isempty(maxLen) || maxLen < 1
    maxLen = 1;
end
maxLen = double(maxLen);

charData = repmat(' ',nObs,maxLen);

for ii = 1:nObs
    s = char(x(ii));
    if ~isempty(s)
        n = min(numel(s),maxLen);
        charData(ii,1:n) = s(1:n);
    end
end

strlenDim = ['strlen_' varName];

nccreate(ncFile,varName, ...
    'Dimensions',{'obs',nObs,strlenDim,maxLen}, ...
    'Datatype','char')

ncwrite(ncFile,varName,charData)

end
