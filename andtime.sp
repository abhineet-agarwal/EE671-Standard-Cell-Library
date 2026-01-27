* and2b_timing_final3.sp
* Robust timing sweep for AND2B PEX (user's PEX lines left unchanged)
.lib /usr/local/share/pdk/sky130A/libs.tech/ngspice/sky130.lib.spice tt

* ------------------ USER PEX (VERBATIM) ------------------
X0 a_661_14# a_365_18# vdd vdd sky130_fd_pr__pfet_01v8 ad=0.252 pd=2.28 as=0.252 ps=2.16 w=0.84 l=0.15
X1 a_661_14# B vdd vdd sky130_fd_pr__pfet_01v8 ad=0.252 pd=2.28 as=0.252 ps=2.16 w=0.84 l=0.15
X2 a_365_18# A vss vss sky130_fd_pr__nfet_01v8 ad=0.126 pd=1.44 as=0.126 ps=1.29 w=0.42 l=0.15
X3 out a_661_14# vss vss sky130_fd_pr__nfet_01v8 ad=0.126 pd=1.44 as=0.126 ps=1.29 w=0.42 l=0.15
X4 a_365_18# A vdd vdd sky130_fd_pr__pfet_01v8 ad=0.378 pd=3.12 as=0.378 ps=3.24 w=1.26 l=0.15
X5 out a_661_14# vdd vdd sky130_fd_pr__pfet_01v8 ad=0.378 pd=3.12 as=0.378 ps=3.24 w=1.26 l=0.15
X6 a_706_14# a_365_18# a_661_14# vss sky130_fd_pr__nfet_01v8 ad=0.252 pd=2.28 as=0.252 ps=2.28 w=0.84 l=0.15
X7 a_706_14# B vss vss sky130_fd_pr__nfet_01v8 ad=0.252 pd=2.28 as=0.252 ps=2.58 w=0.84 l=0.15
C0 B a_661_14# 0.08378f
C1 a_706_14# A 0
C2 vdd a_365_18# 0.18927f
C3 a_706_14# a_661_14# 0.14829f
C4 out a_661_14# 0.05236f
C5 B vdd 0.04561f
C6 vdd a_706_14# 0.07573f
C7 B a_365_18# 0.00598f
C8 a_706_14# a_365_18# 0.00568f
C9 vdd out 0.1159f
C10 a_365_18# out 0
C11 B a_706_14# 0.01463f
C12 A a_661_14# 0
C13 B out 0
C14 a_706_14# out 0
C15 vdd A 0.04887f
C16 vdd a_661_14# 0.26872f
C17 A a_365_18# 0.05424f
C18 a_365_18# a_661_14# 0.05568f
C19 out vss 0.14961f
C20 B vss 0.24799f
C21 A vss 0.23046f
C22 vdd vss 2.27435f
C23 a_706_14# vss 0.56595f
C24 a_661_14# vss 0.84651f
C25 a_365_18# vss 0.5727f
* ------------------ END USER PEX ------------------

* Supplies
Vdd vdd 0 DC 1.8
Vss vss 0 DC 0

* DC shunts to give internal nodes a DC path
Rsh_a661 a_661_14# 0 1e9
Rsh_a365 a_365_18# 0 1e9
Rsh_a706 a_706_14# 0 1e9

* Output pad so we can add Cload
Rtie out outnode 1u
.param output_load = 0.5f
Cload outnode 0 {output_load}

* Parameters
.param input_slew = 10p
.param pa = 1.8
.param pb = 1.8

* Create local nodes for series resistor damping:
* VinA_src drives node VA_DRV through RsA, node VA_DRV connects to cell pin A
* VinB_src drives node VB_DRV through RsB to B
Vina_src VA_DRV 0 pulse(0 {pa} 1n {input_slew} {input_slew} 6n 12n)
Rsa VA_DRV A 50
Vinb_src VB_DRV 0 pulse(0 {pb} 1n {input_slew} {input_slew} 6n 12n)
Rsb VB_DRV B 50

* Note: large pulse width (6ns) and period (12ns) + tran window (20ns) ensures edges occur fully inside window.

.tran 1p 20n

.control
* Sweep sets
set input_slews = ( 10p 100p 1000p )
set output_loads = ( 0.5f 10f 100f )

echo "=== TIMING CHARACTERIZATION RESULTS (AND2B) ==="
echo "Related | InSlew(ps) | OutLoad(fF) | Rise_Trans(ns) | Fall_Trans(ns) | tp_rise(ns) | tp_fall(ns)"
echo "--------|-----------|-------------|----------------|----------------|-------------|------------"

* RELATED = A (A toggles; B held low)
foreach in_slew $input_slews
    foreach out_cap $output_loads
        alterparam input_slew = $in_slew
        alterparam output_load = $out_cap
        * A active, B held low
        alterparam pa = 1.8
        alterparam pb = 0
        alter @Cload[capacitance] = $out_cap

        reset
        run

        * Find 20%-80% times (rising & falling) and 50% delays relative to A
        meas tran t_v36_r TRIG v(outnode) VAL=0.36 RISE=1
        meas tran t_v144_r TARG v(outnode) VAL=1.44 RISE=1
        meas tran t_v144_f TRIG v(outnode) VAL=1.44 FALL=1
        meas tran t_v36_f TARG v(outnode) VAL=0.36 FALL=1

        meas tran t_A50_r TRIG v(A) VAL=0.9 RISE=1
        meas tran t_Y50_r TARG v(outnode) VAL=0.9 RISE=1
        meas tran t_A50_f TRIG v(A) VAL=0.9 FALL=1
        meas tran t_Y50_f TARG v(outnode) VAL=0.9 FALL=1

        * Use safe let with fallbacks: if a measure is missing, ngspice will set it to zero -> we guard via check
        * Compute only when all measurements exist
        if ( t_v36_r > 0 & t_v144_r > 0 & t_v144_f > 0 & t_v36_f > 0 & t_A50_r > 0 & t_Y50_r > 0 & t_A50_f > 0 & t_Y50_f > 0 )
            let rise_trans = t_v144_r - t_v36_r
            let fall_trans = t_v36_f - t_v144_f
            let tp_rise = t_Y50_r - t_A50_r
            let tp_fall = t_Y50_f - t_A50_f

            let rise_ns = rise_trans * 1e9
            let fall_ns = fall_trans * 1e9
            let tp_rise_ns = tp_rise * 1e9
            let tp_fall_ns = tp_fall * 1e9
        else
            let rise_ns = -1
            let fall_ns = -1
            let tp_rise_ns = -1
            let tp_fall_ns = -1
        end

        * Format strings
        if $in_slew = 10p
            set in_slew_str = "10"
        else
            if $in_slew = 100p
                set in_slew_str = "100"
            else
                set in_slew_str = "1000"
            end
        end

        if $out_cap = 0.5f
            set out_cap_str = "0.5"
        else
            if $out_cap = 10f
                set out_cap_str = "10"
            else
                set out_cap_str = "100"
            end
        end

        echo "A | " in_slew_str " | " out_cap_str " | " rise_ns " | " fall_ns " | " tp_rise_ns " | " tp_fall_ns
    end
end

* RELATED = B (B toggles; A held low)
foreach in_slew $input_slews
    foreach out_cap $output_loads
        alterparam input_slew = $in_slew
        alterparam output_load = $out_cap
        * B active, A held low
        alterparam pa = 0
        alterparam pb = 1.8
        alter @Cload[capacitance] = $out_cap

        reset
        run

        meas tran t_v36_r TRIG v(outnode) VAL=0.36 RISE=1
        meas tran t_v144_r TARG v(outnode) VAL=1.44 RISE=1
        meas tran t_v144_f TRIG v(outnode) VAL=1.44 FALL=1
        meas tran t_v36_f TARG v(outnode) VAL=0.36 FALL=1

        meas tran t_B50_r TRIG v(B) VAL=0.9 RISE=1
        meas tran t_Y50_r TARG v(outnode) VAL=0.9 RISE=1
        meas tran t_B50_f TRIG v(B) VAL=0.9 FALL=1
        meas tran t_Y50_f TARG v(outnode) VAL=0.9 FALL=1

        if ( t_v36_r > 0 & t_v144_r > 0 & t_v144_f > 0 & t_v36_f > 0 & t_B50_r > 0 & t_Y50_r > 0 & t_B50_f > 0 & t_Y50_f > 0 )
            let rise_trans = t_v144_r - t_v36_r
            let fall_trans = t_v36_f - t_v144_f
            let tp_rise = t_Y50_r - t_B50_r
            let tp_fall = t_Y50_f - t_B50_f

            let rise_ns = rise_trans * 1e9
            let fall_ns = fall_trans * 1e9
            let tp_rise_ns = tp_rise * 1e9
            let tp_fall_ns = tp_fall * 1e9
        else
            let rise_ns = -1
            let fall_ns = -1
            let tp_rise_ns = -1
            let tp_fall_ns = -1
        end

        if $in_slew = 10p
            set in_slew_str = "10"
        else
            if $in_slew = 100p
                set in_slew_str = "100"
            else
                set in_slew_str = "1000"
            end
        end

        if $out_cap = 0.5f
            set out_cap_str = "0.5"
        else
            if $out_cap = 10f
                set out_cap_str = "10"
            else
                set out_cap_str = "100"
            end
        end

        echo "B | " in_slew_str " | " out_cap_str " | " rise_ns " | " fall_ns " | " tp_rise_ns " | " tp_fall_ns
    end
end

echo ""
echo "=== END TIMING SWEEP ==="
.endc
.end
