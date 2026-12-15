// Marker colours of the coverage map (acrex_debug_fnc_coverageDrawCell): finer than the game's own colours.
// q0: no signal, q1..q10: quality in steps of 10 %. g1..g5: gain by the relays, light to dark blue.
// unknown: ACRE2's answer never came.
class CfgMarkerColors {
    class Default;
    class GVAR(unknown): Default {
        name = "Coverage unknown";
        color[] = {0.45, 0.45, 0.45, 1};
        scope = 1;
    };
    class GVAR(q0): Default {
        name = "Coverage 0";
        color[] = {0.40, 0.00, 0.00, 1};
        scope = 1;
    };
    class GVAR(q1): Default {
        name = "Coverage 10";
        color[] = {0.85, 0.10, 0.10, 1};
        scope = 1;
    };
    class GVAR(q2): Default {
        name = "Coverage 20";
        color[] = {0.90, 0.30, 0.10, 1};
        scope = 1;
    };
    class GVAR(q3): Default {
        name = "Coverage 30";
        color[] = {0.95, 0.50, 0.10, 1};
        scope = 1;
    };
    class GVAR(q4): Default {
        name = "Coverage 40";
        color[] = {0.95, 0.70, 0.10, 1};
        scope = 1;
    };
    class GVAR(q5): Default {
        name = "Coverage 50";
        color[] = {0.95, 0.90, 0.10, 1};
        scope = 1;
    };
    class GVAR(q6): Default {
        name = "Coverage 60";
        color[] = {0.75, 0.90, 0.10, 1};
        scope = 1;
    };
    class GVAR(q7): Default {
        name = "Coverage 70";
        color[] = {0.55, 0.85, 0.10, 1};
        scope = 1;
    };
    class GVAR(q8): Default {
        name = "Coverage 80";
        color[] = {0.30, 0.80, 0.15, 1};
        scope = 1;
    };
    class GVAR(q9): Default {
        name = "Coverage 90";
        color[] = {0.10, 0.70, 0.20, 1};
        scope = 1;
    };
    class GVAR(q10): Default {
        name = "Coverage 100";
        color[] = {0.00, 0.50, 0.20, 1};
        scope = 1;
    };
    class GVAR(g1): Default {
        name = "Coverage gain 1";
        color[] = {0.65, 0.80, 1.00, 1};
        scope = 1;
    };
    class GVAR(g2): Default {
        name = "Coverage gain 2";
        color[] = {0.45, 0.65, 1.00, 1};
        scope = 1;
    };
    class GVAR(g3): Default {
        name = "Coverage gain 3";
        color[] = {0.25, 0.45, 0.95, 1};
        scope = 1;
    };
    class GVAR(g4): Default {
        name = "Coverage gain 4";
        color[] = {0.10, 0.25, 0.85, 1};
        scope = 1;
    };
    class GVAR(g5): Default {
        name = "Coverage gain 5";
        color[] = {0.05, 0.10, 0.60, 1};
        scope = 1;
    };
};
