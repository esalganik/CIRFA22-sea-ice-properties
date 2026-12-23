function A05_CIRFA_site_map(projectRoot)
% A05_CIRFA_site_map
% Plot CIRFA22 sampling sites on a regional bathymetric map using M_Map.
% All cores are shown with one marker style. Sampling locations are
% numbered on the map and listed with coordinates in a side panel.

if nargin < 1 || isempty(projectRoot)
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end

assert(exist('m_proj','file')==2, ...
    'M_Map must be installed and on the MATLAB path.');

%% Load processed core summary

S = load(fullfile(projectRoot,'processed','Summary_CIRFA.mat'));
T = S.Summary_CIRFA;

figDir = fullfile(projectRoot,'figures','site_map');
if ~isfolder(figDir)
    mkdir(figDir);
end

%% Preserve published core identifiers

T = sortrows(T,'core_id');
nCore = height(T);

assert(isequal(T.core_id,(1:nCore)'), ...
    'Unexpected core identifiers.');

%% Figure

fig = figure('Color','w','Units','inches', ...
    'Position',[1 1 9.2 5.8]);

% ---------------- MAP AXES ----------------
axMap = axes('Position',[0.07 0.10 0.58 0.82]);
hold(axMap,'on');

m_proj('stereographic', ...
    'lat',79.3, ...
    'long',-10.0, ...
    'radius',3.2, ...
    'rectbox','on');

%% Bathymetry
% Extend depth to 5 km so deep Fram Strait is not clipped.

depth_levels = -5000:250:0;
m_etopo2('contourf',depth_levels,'edgecolor','none');
shading flat

cmap = gray(256);
cmap = 0.15 + 0.80*cmap;
colormap(axMap,cmap)
clim(axMap,[-5000 0])

%% Coastlines

m_gshhs_i('patch',[0.78 0.78 0.78], ...
    'edgecolor','none');
m_gshhs_i('color',[0.45 0.45 0.45], ...
    'linewi',0.6);

%% Grid

m_grid('xtick',-25:5:5, ...
    'ytick',77:1:81, ...
    'tickdir','in', ...
    'linestyle',':', ...
    'color',[0.30 0.30 0.30], ...
    'linewidth',0.4, ...
    'fontsize',10, ...
    'box','on', ...
    'linewi',0.6);

%% Plot sampling sites

[xSite,ySite] = m_ll2xy(T.lon_degE,T.lat_degN);

siteColor = [0.00 0.45 0.74];
markerSize = 4.5;
labelSize = 9;

plot(axMap,xSite,ySite,'o', ...
    'MarkerSize',markerSize, ...
    'MarkerFaceColor',siteColor, ...
    'MarkerEdgeColor','k', ...
    'LineWidth',0.5, ...
    'LineStyle','none');

%% Regional labels

geoColor = [0.35 0.35 0.35];

m_text(-20.0,80.4,'Greenland', ...
    'FontSize',11, ...
    'Color',geoColor, ...
    'Rotation',0, ...
    'HorizontalAlignment','center');

m_text(-13.5,79.7,'Belgica Bank', ...
    'FontSize',11, ...
    'FontAngle','italic', ...
    'Color',geoColor, ...
    'HorizontalAlignment','center');

m_text(-1,78.8,'Fram Strait', ...
    'FontSize',11, ...
    'FontAngle','italic', ...
    'Color',[0.85 0.85 0.85], ...
    'HorizontalAlignment','center');

%% Colorbar

cb = colorbar(axMap,'eastoutside');
cb.Ticks = [-5000 -4000 -3000 -2000 -1000 0];
cb.TickLabels = {'5','4','3','2','1','0'};
cb.FontSize = 10;
cb.Label.String = 'Depth (km)';
cb.Label.FontSize = 12;
cb.LineWidth = 0.6;
cb.TickDirection = 'out';
%% Automatic label placement

drawnow;

% Convert physical font dimensions to projected map coordinates.
oldUnits = axMap.Units;
axMap.Units = 'inches';
axPos = axMap.Position;
axMap.Units = oldUnits;

xLim = axMap.XLim;
yLim = axMap.YLim;

xPerPt = diff(xLim)/(72*axPos(3));
yPerPt = diff(yLim)/(72*axPos(4));

% Work in physical display coordinates (points).
xp = (xSite(:)-xLim(1))/xPerPt;
yp = (ySite(:)-yLim(1))/yPerPt;

mapW = diff(xLim)/xPerPt;
mapH = diff(yLim)/yPerPt;

% Place labels at the most crowded sites first.
neighborDistance = hypot(xp-xp',yp-yp');
crowding = sum(neighborDistance<25,2)-1;

[~,labelOrder] = sort(crowding,'descend');

occupiedBoxes = zeros(0,4);
labelXY = nan(nCore,2);

% Bounding boxes around sampling markers.
r = markerSize/2+1.5;

markerBoxes = [xp-r,yp-r, ...
    repmat(2*r,nCore,2)];

for j = 1:nCore

    i = labelOrder(j);
    label = sprintf('%d',i);

    labelW = (numel(label)+0.8)*labelSize*0.65;
    labelH = labelSize*1.5;

    bestScore = Inf;
    bestXY = [NaN NaN];
    bestBox = nan(1,4);

    % Search increasing distances and multiple directions.
    for gap = [7 10 14 19 25 33 43 55]

        for angle = 0:15:345

            tx = xp(i)+gap*cosd(angle);
            ty = yp(i)+gap*sind(angle);

            box = [tx-labelW/2, ...
                   ty-labelH/2, ...
                   labelW,labelH];

            % Keep labels inside the map.
            if box(1)<3 || ...
               box(2)<3 || ...
               box(1)+box(3)>mapW-3 || ...
               box(2)+box(4)>mapH-3
                continue
            end

            % Reject overlap with previously placed labels.
            collision = false;

            for q = 1:size(occupiedBoxes,1)
                if overlapArea(box,occupiedBoxes(q,:))>0
                    collision = true;
                    break
                end
            end

            if collision
                continue
            end

            % Reject overlap with any sampling marker.
            for q = 1:nCore
                if overlapArea(box,markerBoxes(q,:))>0
                    collision = true;
                    break
                end
            end

            if collision
                continue
            end

            % Prefer short leader lines.
            score = hypot(tx-xp(i),ty-yp(i));

            if score<bestScore
                bestScore = score;
                bestXY = [tx ty];
                bestBox = box;
            end

        end
    end

    assert(all(isfinite(bestXY)), ...
        'Could not place label for core %d.',i);

    occupiedBoxes(end+1,:) = bestBox;
    labelXY(i,:) = bestXY;

end

%% Draw leader lines first

for i = 1:nCore

    tx = xLim(1)+labelXY(i,1)*xPerPt;
    ty = yLim(1)+labelXY(i,2)*yPerPt;

    line(axMap,[xSite(i) tx],[ySite(i) ty], ...
        'Color',[0.25 0.25 0.25], ...
        'LineWidth',0.5);

end

%% Draw labels above leader lines

for i = 1:nCore

    tx = xLim(1)+labelXY(i,1)*xPerPt;
    ty = yLim(1)+labelXY(i,2)*yPerPt;

    text(axMap,tx,ty,sprintf('%d',i), ...
        'HorizontalAlignment','center', ...
        'VerticalAlignment','middle', ...
        'FontSize',labelSize, ...
        'FontWeight','normal', ...
        'Color','k', ...
        'BackgroundColor','w', ...
        'Margin',0.5, ...
        'Clipping','on');

end

% Redraw markers above the leader lines.
plot(axMap,xSite,ySite,'o', ...
    'MarkerSize',markerSize, ...
    'MarkerFaceColor',siteColor, ...
    'MarkerEdgeColor','k', ...
    'LineWidth',0.5, ...
    'LineStyle','none');

% ---------------- SIDE PANEL WITH CORE LOCATIONS ----------------
axTxt = axes('Position',[0.70 0.10 0.27 0.82]);
axis(axTxt,'off')
hold(axTxt,'on')

text(0.00,1.00,'Core locations', ...
    'FontSize',12, ...
    'FontWeight','bold', ...
    'VerticalAlignment','top');

y = 0.95;
dyTxt = 0.078;

for i = 1:nCore
    line1 = sprintf('%2d. %s', i, T.core{i});
    line2 = sprintf('    %.4f°N, %.4f°W', ...
    T.lat_degN(i),abs(T.lon_degE(i)));

    text(0.00,y,line1, ...
        'FontSize',10, ...
        'Interpreter','none', ...
        'VerticalAlignment','top');

    text(0.00,y-0.030,line2, ...
        'FontSize',9, ...
        'Color',[0.25 0.25 0.25], ...
        'VerticalAlignment','top');

    y = y - dyTxt;
end

%% Export

outFile = fullfile(figDir,'CIRFA_sampling_sites.png');
exportgraphics(fig,outFile,'Resolution',300);

fprintf('Saved sampling-site map to:\n%s\n',outFile);

end
function area = overlapArea(a,b)
% Intersection area of two rectangular bounding boxes.

w = max(0,min(a(1)+a(3),b(1)+b(3)) ...
    -max(a(1),b(1)));

h = max(0,min(a(2)+a(4),b(2)+b(4)) ...
    -max(a(2),b(2)));

area = w*h;

end