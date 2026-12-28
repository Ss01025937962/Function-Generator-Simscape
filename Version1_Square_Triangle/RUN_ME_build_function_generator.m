%% RUN_ME_build_function_generator.m
% Builds the Simscape circuit of Figure 11-8 (integrator + Schmitt trigger
% function generator) with the same components as the schematic:
%   R1 frequency-control potentiometer, R2, C1, op-amp U1 (integrator),
%   R3, R4, op-amp U2 (Schmitt trigger), +Vcc / -Vee supplies, grounds,
% then saves it as function_generator_circuit.slx and runs it.
%
% Requirements: MATLAB R2019b or newer, Simulink, Simscape.
% Keep these files together in ONE folder and make it the current folder:
%   RUN_ME_build_function_generator.m
%   opamp_sat.ssc       + opamp_sat.png       (op-amp, triangle symbol)
%   potentiometer.ssc   + potentiometer.png   (3-terminal pot symbol)
%   vprobe.ssc                                 (scope probe)

clear; clc;
mdl = 'function_generator_circuit';

%% 1) Component values (stored in the model: Model Properties > Callbacks > InitFcn)
P = sprintf([ ...
    'Vcc  = 12;      %% +Vcc supply [V]\n' ...
    'Vee  = -12;     %% -Vee supply [V]\n' ...
    'Rpot = 10e3;    %% R1 frequency-control pot [ohm]\n' ...
    'k    = 1.0;     %% pot wiper position 0..1 (1 = top)\n' ...
    'R2v  = 10e3;    %% integrator input resistor [ohm]\n' ...
    'C1v  = 47e-9;   %% integrator capacitor [F]\n' ...
    'R3v  = 10e3;    %% Schmitt input resistor [ohm]\n' ...
    'R4v  = 20e3;    %% Schmitt feedback resistor [ohm]\n']);
eval(P);

%% 2) New model
if bdIsLoaded(mdl), close_system(mdl, 0); end
if exist([mdl '.slx'], 'file'), delete([mdl '.slx']); end
new_system(mdl);
set_param(mdl, 'InitFcn', P, 'PreLoadFcn', P, 'Solver', 'ode23t', ...
    'StopTime', '8e-3', 'MaxStep', '2e-6', 'RelTol', '1e-4');
B = @(name) [mdl '/' name];

%% 3) Library blocks (looked up by name)
L.R    = libBlock('fl_lib', 'Resistor');
L.C    = libBlock('fl_lib', 'Capacitor');
L.GND  = libBlock('fl_lib', 'Electrical Reference');
L.DC   = libBlock('fl_lib', 'DC Voltage Source');
L.SC   = libBlock('nesl_utility', 'Solver Configuration');
L.PS2S = libBlock('nesl_utility', 'PS-Simulink Converter');

%% 4) Place the components  (Position = [left top right bottom], laid out like the figure)
% ---------------- Integrator section ----------------
POT = addSsc('potentiometer', B('R1 Frequency control'), [ 60 230 100 310]);
set_param(POT, 'Rtot', 'Rpot', 'k', 'k');
add_block(L.R,  B('R2'), 'Position', [150 240 210 260]);  setVal(B('R2'), 'R2v');
add_block(L.C,  B('C1'), 'Position', [285 130 335 160]);  setVal(B('C1'), 'C1v');
U1  = addSsc('opamp_sat', B('U1 Integrator'), [270 230 350 310]);
% ---------------- Schmitt trigger section ----------------
add_block(L.R,  B('R3'), 'Position', [450 260 510 280]);  setVal(B('R3'), 'R3v');
add_block(L.R,  B('R4'), 'Position', [575 110 625 130]);  setVal(B('R4'), 'R4v');
U2  = addSsc('opamp_sat', B('U2 Schmitt trigger'), [560 210 640 290]);
% ---------------- Grounds ----------------
add_block(L.GND, B('GND pot'), 'Position', [ 65 350  95 380]);
add_block(L.GND, B('GND U1+'), 'Position', [215 320 245 350]);
add_block(L.GND, B('GND U2-'), 'Position', [495 190 525 220]);
% ---------------- Power supplies (+Vcc, -Vee) ----------------
add_block(L.DC, B('+Vcc supply'), 'Position', [ 60 460 100 510]);  setVal(B('+Vcc supply'), 'Vcc');
add_block(L.DC, B('-Vee supply'), 'Position', [180 460 220 510]);  setVal(B('-Vee supply'), 'Vee');
add_block(L.GND, B('GND Vcc'), 'Position', [ 65 550  95 580]);
add_block(L.GND, B('GND Vee'), 'Position', [185 550 215 580]);
add_block(L.SC, B('Solver Configuration'), 'Position', [130 380 190 400]);
% ---------------- Measurement ----------------
PR2 = addSsc('vprobe', B('Probe V2'), [420 380 460 400]);
PR3 = addSsc('vprobe', B('Probe V3'), [700 330 740 350]);
add_block(L.PS2S, B('PS-S V2'), 'Position', [500 380 530 400]);
add_block(L.PS2S, B('PS-S V3'), 'Position', [780 330 810 350]);
trySet(B('PS-S V2'), 'Unit', 'V');  trySet(B('PS-S V3'), 'Unit', 'V');
add_block('simulink/Sinks/Scope', B('Scope'), 'NumInputPorts', '2', 'Position', [880 330 920 410]);
add_block('simulink/Sinks/To Workspace', B('V2 log'), 'VariableName', 'v2', ...
          'SaveFormat', 'Timeseries', 'Position', [580 430 640 450]);
add_block('simulink/Sinks/To Workspace', B('V3 log'), 'VariableName', 'v3', ...
          'SaveFormat', 'Timeseries', 'Position', [880 440 940 460]);

%% 5) Wiring
% Pins: pinAt(block, side, n) -> n-th pin on that side (top-to-bottom / left-to-right)
%       term(block, n)        -> terminal n of a 2-terminal part (left/top first)
U1m = pinAt(U1,'left',1);  U1p = pinAt(U1,'left',2);  U1o = pinAt(U1,'right',1);
U2m = pinAt(U2,'left',1);  U2p = pinAt(U2,'left',2);  U2o = pinAt(U2,'right',1);

% Node V3: Schmitt output -> R4, top of pot (long feedback wire), probe
wire(mdl, U2o, term(B('R4'),2));
wire(mdl, U2o, pinAt(POT,'top',1));
wire(mdl, U2o, pinAt(PR3,'left',1));
% Pot bottom -> ground ; wiper -> R2
wire(mdl, pinAt(POT,'bottom',1), term(B('GND pot'),1));
wire(mdl, pinAt(POT,'right',1),  term(B('R2'),1));
% Integrator summing node: R2, C1, U1(-) ;  U1(+) -> ground
wire(mdl, term(B('R2'),2), U1m);
wire(mdl, term(B('C1'),1), U1m);
wire(mdl, U1p, term(B('GND U1+'),1));
% Node V2: integrator output -> C1, R3, probe
wire(mdl, U1o, term(B('C1'),2));
wire(mdl, U1o, term(B('R3'),1));
wire(mdl, U1o, pinAt(PR2,'left',1));
% Schmitt (+) node: R3, R4 ;  U2(-) -> ground
wire(mdl, term(B('R3'),2), U2p);
wire(mdl, term(B('R4'),1), U2p);
wire(mdl, U2m, term(B('GND U2-'),1));
% Supplies: one side to ground, other side is the +Vcc / -Vee net
wire(mdl, term(B('+Vcc supply'),2), term(B('GND Vcc'),1));
wire(mdl, term(B('-Vee supply'),2), term(B('GND Vee'),1));
supply(mdl, '+Vcc', term(B('+Vcc supply'),1), ...
       {pinAt(U1,'top',1), pinAt(U2,'top',1)}, [[ 30 440 60 455]; [295 195 325 210]; [585 175 615 190]]);
supply(mdl, '-Vee', term(B('-Vee supply'),1), ...
       {pinAt(U1,'bottom',1), pinAt(U2,'bottom',1)}, [[150 440 180 455]; [295 330 325 345]; [585 310 615 325]]);
% Solver configuration on the ground node
wire(mdl, term(B('Solver Configuration'),1), pinAt(POT,'bottom',1));
% Probes -> Simulink -> Scope / workspace
wire(mdl, pinAt(PR2,'right',1), term(B('PS-S V2'),1));
wire(mdl, pinAt(PR3,'right',1), term(B('PS-S V3'),1));
add_line(mdl, 'PS-S V3/1', 'Scope/1',  'autorouting', 'on');
add_line(mdl, 'PS-S V2/1', 'Scope/2',  'autorouting', 'on');
add_line(mdl, 'PS-S V2/1', 'V2 log/1', 'autorouting', 'on');
add_line(mdl, 'PS-S V3/1', 'V3 log/1', 'autorouting', 'on');

%% 6) Save, open, simulate, plot
save_system(mdl);
open_system(mdl);
out = sim(mdl);

t2 = out.v2.Time; V2 = squeeze(out.v2.Data);
t3 = out.v3.Time; V3 = squeeze(out.v3.Data);
idx = find(V3(1:end-1) < 0 & V3(2:end) >= 0);
f_meas   = 1/mean(diff(t3(idx(2:end))));
f_theory = k*R4v/(4*R3v*(R2v + k*(1-k)*Rpot)*C1v);

figure('Name', 'Function generator - Simscape circuit');
subplot(2,1,1); plot(t3*1e3, V3, 'LineWidth', 1.2); grid on;
ylabel('V_3  Schmitt output [V]');
title(sprintf('f = %.1f Hz  (theory %.1f Hz)', f_meas, f_theory));
subplot(2,1,2); plot(t2*1e3, V2, 'LineWidth', 1.2); grid on;
ylabel('V_2  integrator output [V]'); xlabel('time [ms]');
fprintf('Frequency: simulated %.1f Hz, theory %.1f Hz\n', f_meas, f_theory);

%% ======================== helper functions ========================
function p = libBlock(lib, name)
% Library block path, found by name (survives library re-organisation).
    load_system(lib);
    b = find_system(lib, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'Name', name);
    if isempty(b), error('Block "%s" not found in %s', name, lib); end
    p = b{1};
end

function blk = addSsc(comp, dst, pos)
% Place a custom Simscape component from its .ssc file (icon = matching .png).
    blk = dst;
    try   % Simscape Component block (R2019b+)
        add_block(libBlock('nesl_utility', 'Simscape Component'), dst, 'Position', pos);
        set_param(dst, 'SourceFile', comp);
    catch % fallback: build a block library from a package folder
        if getSimulinkBlockHandle(dst) ~= -1, delete_block(dst); end
        if ~exist('fgcomp_lib.slx', 'file')
            if ~exist('+fgcomp', 'dir'), mkdir('+fgcomp'); end
            copyfile('*.ssc', '+fgcomp');  copyfile('*.png', '+fgcomp');
            ssc_build('fgcomp');
        end
        load_system('fgcomp_lib');
        b = find_system('fgcomp_lib', 'LookUnderMasks', 'all', 'ComponentPath', ['fgcomp.' comp]);
        add_block(b{1}, dst, 'Position', pos);
    end
end

function setVal(blk, expr)
% Set the main value of a foundation block, whatever the release calls it.
    ref = get_param(blk, 'ReferenceBlock');
    dp  = fieldnames(get_param(blk, 'DialogParameters'));
    if contains(ref, 'Capacitor'),          names = {'c', 'C'};            unit = 'F';
    elseif contains(ref, 'Voltage Source'), names = {'v0', 'v', 'V0'};     unit = 'V';
    else,                                   names = {'R', 'r'};            unit = 'Ohm';
    end
    for nm = names
        if any(strcmp(dp, nm{1}))
            set_param(blk, nm{1}, expr);
            if any(strcmp(dp, [nm{1} '_unit'])), set_param(blk, [nm{1} '_unit'], unit); end
            return
        end
    end
    error('Could not find the value parameter of %s', blk);
end

function [h, side, key] = allPins(blk)
% All physical pins of a block with the side they sit on (from geometry).
    ph = get_param(blk, 'PortHandles');
    h  = [ph.LConn ph.RConn];
    bp = get_param(blk, 'Position');
    cx = (bp(1)+bp(3))/2;  cy = (bp(2)+bp(4))/2;
    hw = (bp(3)-bp(1))/2;  hh = (bp(4)-bp(2))/2;
    side = cell(1, numel(h));  key = zeros(1, numel(h));
    for i = 1:numel(h)
        q = get_param(h(i), 'Position');
        dx = (q(1)-cx)/hw;  dy = (q(2)-cy)/hh;
        if abs(dx) >= abs(dy)
            if dx < 0, side{i} = 'left'; else, side{i} = 'right'; end
            key(i) = q(2);
        else
            if dy < 0, side{i} = 'top'; else, side{i} = 'bottom'; end
            key(i) = q(1);
        end
    end
end

function h = pinAt(blk, where, n)
% n-th pin on one side of a block (ordered top->bottom or left->right).
    [hs, side, key] = allPins(blk);
    sel = find(strcmp(side, where));
    if numel(sel) < n, error('%s has no pin %d on its %s side', blk, n, where); end
    [~, o] = sort(key(sel));
    h = hs(sel(o(n)));
end

function h = term(blk, n)
% Terminal n of a 1- or 2-terminal part: 1 = left/top one, 2 = right/bottom one.
    ph = get_param(blk, 'PortHandles');
    hs = [ph.LConn ph.RConn];
    q  = cell2mat(arrayfun(@(x) get_param(x, 'Position'), hs(:), 'UniformOutput', false));
    [~, o] = sortrows(q, [1 2]);
    h = hs(o(n));
end

function supply(mdl, name, srcPin, loadPins, pos)
% Supply net: connection labels like "+Vcc" in the figure, else plain wires.
    try
        lbl = libBlock('nesl_utility', 'Connection Label');
        allp = [{srcPin}, loadPins];
        for i = 1:numel(allp)
            blk = sprintf('%s/%s label %d', mdl, strrep(name, '+', 'p'), i);
            add_block(lbl, blk, 'Position', pos(i,:));
            set_param(blk, 'Label', name);
            wire(mdl, term(blk, 1), allp{i});
        end
    catch
        old = find_system(mdl, 'SearchDepth', 1, 'Regexp', 'on', 'Name', [strrep(name, '+', 'p') ' label']);
        for i = 1:numel(old), delete_block(old{i}); end
        for i = 1:numel(loadPins), wire(mdl, srcPin, loadPins{i}); end
    end
end

function wire(mdl, h1, h2)
    add_line(mdl, h1, h2, 'autorouting', 'on');
end

function trySet(blk, prm, val)
    try, set_param(blk, prm, val); catch, end
end
