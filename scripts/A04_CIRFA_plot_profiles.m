function A04_CIRFA_plot_profiles(projectRoot,keepIndividualFigures)
% A04_CIRFA_plot_profiles  Visual QC of processed CIRFA core profiles.
% Run from scripts/ after A02, or call with the CIRFA project root.
%   A04_CIRFA_plot_profiles
%   A04_CIRFA_plot_profiles([],true)  % keep individual figures open
% Reads full-precision MAT tables only. Does not change any measurements,
% interpolate temperatures, recalculate properties or overwrite exports.
% Section values are plotted over their original depth intervals; dots mark
% midpoints. Native temperatures are shown at their original depths.
% Manual core temperatures are blue (circles); SIMBA temperatures are
% orange (squares). Filled markers show native observations and open
% markers show interpolated temperatures at density-section midpoints.
% All depths are positive down from the snow/ice interface. Field thickness,
% selected SIMBA interface thickness and deepest density section are shown
% separately. Individual panels share a depth scale within each core;
% overview panels share the full campaign depth scale. X limits are shared
% by variable across all cores and include all finite observations.

if nargin<1 || isempty(projectRoot)
    projectRoot=fileparts(fileparts(mfilename('fullpath')));
end
if nargin<2, keepIndividualFigures=false; end
processedDir=fullfile(projectRoot,'processed');
figureDir=fullfile(projectRoot,'figures','profiles');
individualDir=fullfile(figureDir,'individual');
if ~isfolder(individualDir), mkdir(individualDir); end

A=load(fullfile(processedDir,'Summary_CIRFA.mat'),'Summary_CIRFA');
B=load(fullfile(processedDir,'Sections_CIRFA.mat'),'Sections_CIRFA');
C=load(fullfile(processedDir,'TemperatureProfiles_CIRFA.mat'),'TemperatureProfiles_CIRFA');
U=sortrows(A.Summary_CIRFA,'core_id');
S=B.Sections_CIRFA;
T=C.TemperatureProfiles_CIRFA;
assert(istable(U)&&istable(S)&&istable(T),'Expected CIRFA processed tables.');
assert(numel(unique(U.core_id))==height(U),'Duplicate core IDs in summary.');
assert(all(ismember(S.core_id,U.core_id))&&all(ismember(T.core_id,U.core_id)), ...
    'Core IDs in section or temperature tables do not match summary.');
assert(all(isfinite(S.depth_top_m)&isfinite(S.depth_bottom_m)& ...
    isfinite(S.depth_mid_m)&S.depth_bottom_m>=S.depth_top_m), ...
    'Invalid section depths; check A02 outputs.');

% Colorblind-friendly colors; measurement and correction curves have
% distinct markers in addition to colors. Geometry lines use neutral/blue.
pal.manual=[0.00 0.45 0.70]; pal.simbaTemp=[0.84 0.37 0.00];
pal.lab=[0.18 0.18 0.18]; pal.conn=[0.00 0.55 0.42];
pal.disc=[0.62 0.30 0.62]; pal.sal=[0.00 0.45 0.70];
pal.brine=[0.00 0.45 0.70];
pal.field=[0.25 0.25 0.25]; pal.simba=[0.00 0.45 0.70];
pal.enddepth=[0.52 0.52 0.52];

% Fractions in the MAT files are dimensionless. Convert only for plotting.
L.temp=limits_for([T.temperature_C;S.temperature_C],[-10 0],1);
L.sal=limits_for(S.salinity,[0 12],2);
L.dens=limits_for([S.density_lab_kgm3;S.density_insitu_connected_kgm3; ...
    S.density_insitu_disconnected_kgm3],[850 940],10);
L.brine=limits_for(100*S.brine_volume,[0 20],5);
L.gas=limits_for(100*[S.gas_volume_lab;S.gas_volume_connected; ...
    S.gas_volume_disconnected],[0 10],5);
allDepth=depth_limit(U,S,T);

fprintf('Plotting %d CIRFA cores (%d density sections, %d native temperatures).\n', ...
    height(U),height(S),height(T));
for i=1:height(U)
    u=U(i,:);
    s=sortrows(S(S.core_id==u.core_id,:),{'depth_top_m','depth_bottom_m'});
    t=sortrows(T(T.core_id==u.core_id,:),'depth_m');
    assert(~isempty(s),'No density sections for core %s.',char(string(u.core)));
    ymax=depth_limit(u,s,t);
    f=figure('Color','w','Position',[80 60 1500 850], ...
        'Name',char(string(u.core)),'Visible','off');
    tl=tiledlayout(f,2,3,'TileSpacing','compact','Padding','compact');
    ax=gobjects(6,1);
    for k=1:6
        ax(k)=nexttile(tl,k); hold(ax(k),'on');
    end
    draw_panel(ax(1),'temperature',s,t,u,L,pal,true);
    draw_panel(ax(2),'salinity',s,t,u,L,pal,true);
    draw_panel(ax(3),'labdensity',s,t,u,L,pal,false);
    draw_panel(ax(4),'brine',s,t,u,L,pal,false);
    draw_panel(ax(5),'gas',s,t,u,L,pal,true);
    draw_panel(ax(6),'corrected',s,t,u,L,pal,true);
    for k=1:6
        style_axis(ax(k),ymax,11);
        ylabel(ax(k),'Depth below ice surface (m)');
    end
    dateLabel=char(string(u.date,'dd MMM yyyy'));
    heading=sprintf('CIRFA22 | %s | %s | %s, %s ice', ...
        char(string(u.core)),dateLabel,char(string(u.ice_age)),char(string(u.ice_environment)));
    info=sprintf('Ice thickness: %s m    Snow depth: %s m    Temperature matches: %d/%d', ...
        number_text(u.ice_thickness_m,2),number_text(u.snow_thickness_m,3), ...
        sum(isfinite(s.temperature_C)),height(s));
    if isfinite(u.simba_ice_thickness_m)
        info=sprintf('%s    SIMBA ice: %.3f m',info,u.simba_ice_thickness_m);
    end
    if ~isempty(t)
        info=sprintf('%s\nTemperature source: %s',info,char(string(u.temperature_source)));
        if isfinite(u.simba_ice_thickness_m)
            info=sprintf('%s | %s UTC',info,char(string(u.temperature_time_utc)));
        end
    else
        info=sprintf('%s\nNo in-situ temperature profile available',info);
    end
    title(tl,{heading,info},'FontSize',13,'FontWeight','normal','Interpreter','none');
    safe=regexprep(char(string(u.core)),'[^A-Za-z0-9_-]+','_');
    out=fullfile(individualDir,sprintf('%02d_%s.png',u.core_id,safe));
    exportgraphics(f,out,'Resolution',300);
    if keepIndividualFigures, f.Visible='on'; else, close(f); end
    fprintf('  %s\n',out);
end

% Campaign overviews: all cores, including cores with no temperature data.
% A spare tile contains the legend. No profiles are normalized by thickness.
make_overview('temperature','Temperature (native and matched)', ...
    'Overview_temperature.png',U,S,T,L,pal,allDepth,figureDir);
make_overview('salinity','Salinity', ...
    'Overview_salinity.png',U,S,T,L,pal,allDepth,figureDir);
make_overview('corrected','Laboratory and corrected density', ...
    'Overview_density.png',U,S,T,L,pal,allDepth,figureDir);
fprintf('Profile figures saved to %s\n',figureDir);
end

function draw_panel(ax,kind,s,t,u,L,pal,showLegend)
% Draw geometry first so measurements remain visible above the reference lines.
g=geometry_lines(ax,u,pal);
handles=gobjects(0,1); names={};
switch kind
    case 'temperature'
        % Use explicit temperature provenance, not core name or geometry.
        isSIMBA=startsWith(string(u.temperature_source),'SIMBA','IgnoreCase',true);
        if isSIMBA
            c=pal.simbaTemp; marker='s'; nativeStyle='--'; sourceLabel='SIMBA';
        else
            c=pal.manual; marker='o'; nativeStyle='-'; sourceLabel='Manual';
        end
        if any(isfinite(t.temperature_C)&isfinite(t.depth_m))
            h=plot(ax,t.temperature_C,t.depth_m,[nativeStyle marker],'Color',c, ...
                'LineWidth',1.25,'MarkerSize',3,'MarkerFaceColor',c);
            handles(end+1,1)=h; names{end+1}=[sourceLabel ' native'];
        end
        [handles,names]=add_section(ax,s,s.temperature_C,c,marker, ...
            [sourceLabel ' matched'],handles,names,false);
        xlim(ax,L.temp); xlabel(ax,'Temperature (°C)'); title(ax,'(a) Temperature');
        if isempty(handles), missing_text(ax,'No in-situ temperature'); end
    case 'salinity'
        [handles,names]=add_section(ax,s,s.salinity,pal.sal,'o','Salinity',handles,names);
        xlim(ax,L.sal); xlabel(ax,'Practical salinity'); title(ax,'(b) Salinity');
        if isempty(handles), missing_text(ax,'No salinity'); end
        % Salinity panel carries the geometry legend; absent lines omitted.
        handles=g.handles; names=g.names;
    case 'labdensity'
        [handles,names]=add_section(ax,s,s.density_lab_kgm3,pal.lab,'o','Laboratory',handles,names);
        xlim(ax,L.dens); xlabel(ax,'Density (kg m^{-3})'); title(ax,'(c) Laboratory density');
        if isempty(handles), missing_text(ax,'No laboratory density'); end
    case 'brine'
        [handles,names]=add_section(ax,s,100*s.brine_volume,pal.brine,'o','Brine',handles,names);
        xlim(ax,L.brine); xlabel(ax,'Brine volume (%)'); title(ax,'(d) Brine volume');
        if isempty(handles), missing_text(ax,'No derived brine volume'); end
    case 'gas'
        [handles,names]=add_section(ax,s,100*s.gas_volume_lab,pal.lab,'o','Laboratory',handles,names);
        [handles,names]=add_section(ax,s,100*s.gas_volume_connected,pal.conn,'s','Connected',handles,names);
        [handles,names]=add_section(ax,s,100*s.gas_volume_disconnected,pal.disc,'d','Disconnected',handles,names);
        xlim(ax,L.gas); xlabel(ax,'Gas volume (%)'); title(ax,'(e) Gas volume');
        if isempty(handles), missing_text(ax,'No derived gas volume'); end
    case 'corrected'
        [handles,names]=add_section(ax,s,s.density_lab_kgm3,pal.lab,'o','Laboratory',handles,names);
        [handles,names]=add_section(ax,s,s.density_insitu_connected_kgm3,pal.conn,'s','Connected',handles,names);
        [handles,names]=add_section(ax,s,s.density_insitu_disconnected_kgm3,pal.disc,'d','Disconnected',handles,names);
        xlim(ax,L.dens); xlabel(ax,'Density (kg m^{-3})'); title(ax,'(f) In-situ density corrections');
        if ~any(isfinite(s.density_insitu_connected_kgm3)|isfinite(s.density_insitu_disconnected_kgm3))
            text(ax,0.04,0.94,'Laboratory only','Units','normalized','VerticalAlignment','top', ...
                'Color',[0.4 0.4 0.4],'FontSize',10,'Interpreter','none');
        end
end
if showLegend && ~isempty(handles)
    legend(ax,handles,names,'Location','southoutside','Orientation','horizontal', ...
        'NumColumns',min(2,numel(handles)),'Box','off','FontSize',9,'Interpreter','none');
end
end

function [hlist,names]=add_section(ax,s,v,c,marker,label,hlist,names,filled)
% Separate section intervals: no connection across missing or overlapping
% sections; the original tops, bottoms and midpoints are not modified.
% Temperature matches use open markers; other variables retain filled markers.
if nargin<9, filled=true; end
face=c;
if ~filled, face='none'; end
k=isfinite(v)&isfinite(s.depth_top_m)&isfinite(s.depth_bottom_m)&isfinite(s.depth_mid_m);
if ~any(k), return; end
v=v(k); z0=s.depth_top_m(k); z1=s.depth_bottom_m(k); zm=s.depth_mid_m(k);
xx=reshape([v';v';nan(1,numel(v))],[],1);
zz=reshape([z0';z1';nan(1,numel(v))],[],1);
plot(ax,xx,zz,'-','Color',c,'LineWidth',1.4,'HandleVisibility','off');
h=plot(ax,v,zm,marker,'LineStyle','none','MarkerSize',3.7, ...
    'MarkerEdgeColor',c,'MarkerFaceColor',face,'Color',c);
hlist(end+1,1)=h; names{end+1}=label;
end

function g=geometry_lines(ax,u,pal)
g.handles=gobjects(0,1); g.names={};
% Show deepest recorded section first, then field and SIMBA thickness.
if isfinite(u.density_profile_end_m)
    g.handles(end+1,1)=yline(ax,u.density_profile_end_m,':','Color',pal.enddepth,'LineWidth',1.2);
    g.names{end+1}='Density profile end';
end
if isfinite(u.ice_thickness_measured_m)
    g.handles(end+1,1)=yline(ax,u.ice_thickness_measured_m,'--','Color',pal.field,'LineWidth',1.1);
    g.names{end+1}='Field ice bottom';
end
if isfinite(u.simba_ice_thickness_m)
    g.handles(end+1,1)=yline(ax,u.simba_ice_thickness_m,'-.','Color',pal.simba,'LineWidth',1.1);
    g.names{end+1}='SIMBA ice bottom';
end
end

function style_axis(ax,ymax,fs)
set(ax,'YDir','reverse','YLim',[0 ymax],'FontName','Arial','FontSize',fs, ...
    'TickDir','out','Box','on','LineWidth',0.8,'Layer','top','XGrid','off','YGrid','off');
end

function missing_text(ax,msg)
text(ax,0.5,0.5,msg,'Units','normalized','HorizontalAlignment','center', ...
    'VerticalAlignment','middle','FontSize',10,'Color',[0.4 0.4 0.4], ...
    'Interpreter','none');
end

function y=depth_limit(u,s,t)
z=[s.depth_bottom_m;t.depth_m;u.ice_thickness_measured_m; ...
    u.simba_ice_thickness_m;u.density_profile_end_m];
z=z(isfinite(z));
if isempty(z), y=1; else, y=max(0.25,ceil((max(z)+0.04)/0.25)*0.25); end
end

function lim=limits_for(v,minimum,step)
v=v(isfinite(v));
if isempty(v), lim=minimum; return; end
lo=min(minimum(1),floor(min(v)/step)*step);
hi=max(minimum(2),ceil(max(v)/step)*step);
% Small margin for observations exactly on a bound.
if min(v)==lo && lo~=0, lo=lo-step*0.1; end
if max(v)==hi && hi~=0, hi=hi+step*0.1; end
lim=[lo hi];
end

function str=number_text(x,n)
if isfinite(x), str=sprintf('%.*f',n,x); else, str='NA'; end
end

function make_overview(kind,heading,filename,U,S,T,L,pal,ymax,figureDir)
n=height(U); nr=ceil((n+1)/4);
f=figure('Color','w','Position',[80 40 1350 max(750,290*nr)],'Name',heading,'Visible','off');
tl=tiledlayout(f,nr,4,'TileSpacing','compact','Padding','compact');
for i=1:n
    u=U(i,:); s=sortrows(S(S.core_id==u.core_id,:),{'depth_top_m','depth_bottom_m'});
    t=sortrows(T(T.core_id==u.core_id,:),'depth_m');
    ax=nexttile(tl,i); hold(ax,'on');
    draw_panel(ax,kind,s,t,u,L,pal,false);
    style_axis(ax,ymax,10);
    coreTitle=sprintf('%s | %s',char(string(u.core)),char(string(u.ice_age)));
    if strcmp(kind,'temperature')
        if isempty(t)
            sourceTitle='No temperature profile';
        elseif startsWith(string(u.temperature_source),'SIMBA','IgnoreCase',true)
            sourceTitle='SIMBA';
        else
            sourceTitle='Manual';
        end
        coreTitle={coreTitle,sourceTitle};
    end
    title(ax,coreTitle,'FontSize',10,'FontWeight','normal','Interpreter','none');
    if mod(i-1,4)==0, ylabel(ax,'Depth (m)'); else, ax.YTickLabel=[]; end
end
% Dedicated legend tile; dummy handles reproduce the plotted line styles.
ax=nexttile(tl,n+1); hold(ax,'on'); axis(ax,'off');
h=gobjects(0,1); names={};
switch kind
    case 'temperature'
        h(end+1,1)=plot(ax,NaN,NaN,'-o','Color',pal.manual, ...
            'MarkerFaceColor',pal.manual,'LineWidth',1.25);
        names{end+1}='Manual: native';
        h(end+1,1)=plot(ax,NaN,NaN,'-o','Color',pal.manual, ...
            'MarkerFaceColor','none','LineWidth',1.4);
        names{end+1}='Manual: section-matched';
        h(end+1,1)=plot(ax,NaN,NaN,'--s','Color',pal.simbaTemp, ...
            'MarkerFaceColor',pal.simbaTemp,'LineWidth',1.25);
        names{end+1}='SIMBA: native';
        h(end+1,1)=plot(ax,NaN,NaN,'-s','Color',pal.simbaTemp, ...
            'MarkerFaceColor','none','LineWidth',1.4);
        names{end+1}='SIMBA: section-matched';
    case 'salinity'
        h(end+1,1)=plot(ax,NaN,NaN,'-o','Color',pal.sal,'MarkerFaceColor',pal.sal,'LineWidth',1.4);
        names{end+1}='Section salinity';
    case 'corrected'
        cols=[pal.lab;pal.conn;pal.disc]; markers={'o','s','d'};
        names={'Laboratory density','Connected in-situ density','Disconnected in-situ density'};
        for k=1:3
            h(end+1,1)=plot(ax,NaN,NaN,['-' markers{k}],'Color',cols(k,:), ...
                'MarkerFaceColor',cols(k,:),'LineWidth',1.4);
        end
end
h(end+1,1)=plot(ax,NaN,NaN,':','Color',pal.enddepth,'LineWidth',1.2); names{end+1}='Density profile end';
h(end+1,1)=plot(ax,NaN,NaN,'--','Color',pal.field,'LineWidth',1.1); names{end+1}='Field ice bottom';
h(end+1,1)=plot(ax,NaN,NaN,'-.','Color',pal.simba,'LineWidth',1.1); names{end+1}='SIMBA ice bottom';
legend(ax,h,names,'Location','northwest','Box','off','FontSize',10,'Interpreter','none');
title(tl,['CIRFA22 | ' heading],'FontSize',15,'FontWeight','normal');
exportgraphics(f,fullfile(figureDir,filename),'Resolution',300);
f.Visible='on';
end
