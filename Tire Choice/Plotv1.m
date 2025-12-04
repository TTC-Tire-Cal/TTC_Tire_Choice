% input run numbers, x, y and times
plot1 = [18];
plot2 = [19];
plot3 = [21];
plot4 = [22];

y_axis = 'MZ';
x_axis = 'SA';

y_axis_units = 'lbs';
x_axis_units = 'deg';

poly_smooth   = 9;  % degree of polynomial
smooth_factor = 7;  % smoothing factor

% Base colors: green, blue, dark blue (+ one extra)
colors = [
    0.0 0.45 0.0;   % green
    0.0 0.40 1.0;   % blue
    0.0 0.10 0.40;  % dark blue
    0.2 0.60 0.20   % backup
];

% Filters:
time = [0 800]; % in seconds

filter1      = 'FZ';
filter1_vals = [-150 -200 -250];
tol1         = 15;

filter2      = 'SA';
filter2_vals = [0]; % target slip angle
tol2         = 20;

filter3      = 'IA';
filter3_vals = [2];  % camber angle
tol3         = 0.25;

P_target = 10;  % target pressure for subtitle

ad_info = '';   % extra info in subtitle

% File Routing
outFolder = 'plots_out';
if ~exist(outFolder, 'dir')
    mkdir(outFolder);
end

% Graph layout
t = tiledlayout(2, 2, 'TileSpacing','compact', 'Padding','compact');
plots = [plot1; plot2; plot3; plot4];

deg = char(176); % degree symbol °

for X = 1:4

    nexttile
    hold on
    grid on  % add grid to each tile

    legendEntries = {};
    hLines = [];

    run_num = plots(X,:);

    % Titles
    title(string(y_axis) +  ' (' + string(y_axis_units) + ') vs ' + ...
          string(x_axis) + ' (' + string(x_axis_units) + ')');
    xlabel(string(x_axis) + ' (' + string(x_axis_units) + ')');
    ylabel(string(y_axis) + ' (' + string(y_axis_units) + ')');

    % Constant y-limits
    ylim([-700 700]);

    for Y = 1:(length(time)/2)

        for Z = 1:length(run_num)
            
            this_plot = run_num(Z);
            loadfilename = "A1965run" + this_plot + ".mat";
            s1 = load(loadfilename);

            % Time mask
            mask_time = (s1.ET >= time((Y*2)-1) & s1.ET <= time(Y*2));

            % Initialize masks
            mask1 = false(size(s1.SA));
            filter_1_plot = s1.(filter1);

            mask2 = false(size(s1.SA));
            filter_2_plot = s1.(filter2);

            mask3 = false(size(s1.SA));
            filter_3_plot = s1.(filter3);

            for c = 1:length(filter1_vals)

                % FZ filter
                val1 = filter1_vals(c);
                mask_filter1 = mask1 | (filter_1_plot >= (val1 - tol1) & ...
                                        filter_1_plot <= (val1 + tol1));

                % SA filter
                val2 = filter2_vals(1);
                mask_filter2 = mask2 | (filter_2_plot >= (val2 - tol2) & ...
                                        filter_2_plot <= (val2 + tol2));

                % IA filter
                val3 = filter3_vals(1);
                mask_filter3 = mask3 | (filter_3_plot >= (val3 - tol3) & ...
                                        filter_3_plot <= (val3 + tol3));

                % Combine masks
                mask = mask_filter1 & mask_filter2 & mask_filter3 & mask_time;

                Row1 = s1.(x_axis)(mask);
                Row2 = s1.(y_axis)(mask);

                if isempty(Row1) || numel(Row1) <= poly_smooth
                    continue
                end

                % Smooth and fit
                Row2_smooth = smoothdata(Row2, 'movmean', smooth_factor);
                Row2_poly   = polyfit(Row1, Row2_smooth, poly_smooth);

                % Colors
                base_color   = colors(min(Z, size(colors,1)), :);
                shade_factor = (c+1)/(length(filter1_vals)+1);
                plot_color   = base_color * shade_factor;

                % Raw plot
                plot(Row1, Row2, 'Color', plot_color, 'LineWidth', 0.3)

                % Poly curve (smoothed line thinner)
                h = plot(Row1, polyval(Row2_poly, Row1), ...
                         'Color', plot_color, 'LineWidth', 1.0);

                % Legend
                tire = char(string(s1.tireid));
                legendEntries{end+1} = "Run:" + this_plot + ...
                                       "   " + string(tire(15:end)) + "  " + ...
                                       string(filter1) + ": " + string(filter1_vals(c));
                hLines(end+1) = h;

            end % c
        end % Z
    end % Y

    % Subtitle: only IA and P, with units
    subtitle(...
        string(filter3) + ": " + string(filter3_vals) + deg + "   " + ...
        "P : " + string(P_target) + " psi   " + ...
        string(ad_info) ...
    );

    if ~isempty(hLines)
        legend(hLines, legendEntries, 'Location', 'best');
    end

end % X

filename = fullfile(outFolder, ...
    'plot_4x4_' + string(y_axis) + '_' + string(x_axis));
print(gcf, filename, '-dpng', '-r300');

hold off